#!/usr/bin/env perl
# Re-anchors each finding on its quote, the cited code copied verbatim, for
# triple-review-merge.sh. A wrong line number shows the verifier the wrong
# code; a quote that exists nowhere in the file marks code the reviewer
# invented. Reads findings as JSON lines on stdin, writes them to stdout with
# "line" moved to the quote and "anchor" set when something needs a note.
# Matching ignores whitespace runs and blank lines, so reflowed indentation
# still matches; a quote may start or end mid-line.
use strict;
use warnings;
use JSON::PP;
use Encode qw(decode);

my $codec = JSON::PP->new->utf8->canonical;
my %docs;

sub normalize {
  my ($text) = @_;
  $text =~ s/^\s+|\s+$//g;
  $text =~ s/\s+/ /g;
  return $text;
}

# Non-blank lines joined by "\n", with each joined line's offset and number.
sub load {
  my ($path) = @_;
  return $docs{$path} if exists $docs{$path};
  # Byte-wise decode: a Latin-1 or binary file gets U+FFFD per bad byte, where
  # the :encoding(UTF-8) layer warned once per byte on stderr.
  open my $fh, '<:raw', $path or return $docs{$path} = undef;
  my (@lines, @numbers, @offsets);
  my $length = 0;
  while (my $raw = <$fh>) {
    my $line = normalize(decode('UTF-8', $raw));
    next if $line eq '';
    push @offsets, $length;
    push @lines, $line;
    push @numbers, $.;
    $length += length($line) + 1;
  }
  return $docs{$path} = { text => join("\n", @lines), numbers => \@numbers, offsets => \@offsets };
}

# Index of the joined line holding character $position: binary search.
sub line_index {
  my ($offsets, $position) = @_;
  my ($low, $high) = (0, $#$offsets);
  while ($low < $high) {
    my $middle = int(($low + $high + 1) / 2);
    if ($offsets->[$middle] <= $position) { $low = $middle } else { $high = $middle - 1 }
  }
  return $low;
}

sub quote_text {
  my @lines = grep { /\S/ } split /\n/, shift;
  # Copied from a diff: drop removed lines, which HEAD no longer has, and the
  # one-character +/space markers.
  if (@lines && !grep { !/^[-+ ]/ } @lines and grep { /^[-+]/ } @lines) {
    @lines = map { substr($_, 1) } grep { !/^-/ } @lines;
  }
  return join "\n", grep { $_ ne '' } map { normalize($_) } @lines;
}

while (my $json = <STDIN>) {
  my $finding = $codec->decode($json);
  my ($file, $quote, $line) = @$finding{qw(file quote line)};
  my $doc = (defined $file && !ref $file && -f $file) ? load($file) : undef;
  if ($doc) {
    my $needle = (defined $quote && !ref $quote) ? quote_text($quote) : '';
    if ($needle eq '') {
      $finding->{anchor} = 'no quote';
    } else {
      my @spans;
      for (my $at = index($doc->{text}, $needle); $at >= 0; $at = index($doc->{text}, $needle, $at + 1)) {
        push @spans, [ map { $doc->{numbers}[ line_index($doc->{offsets}, $_) ] } $at, $at + length($needle) - 1 ];
      }
      my $cited = (defined $line && !ref $line && $line =~ /^[1-9][0-9]*$/) ? $line : undef;
      if (!@spans) {
        $finding->{anchor} = 'quote not found';
      } elsif (!defined $cited || !grep { $_->[0] <= $cited && $cited <= $_->[1] } @spans) {
        # Nearest span to the cited line; with no line, the first.
        my ($best) = defined $cited
          ? sort { distance($a, $cited) <=> distance($b, $cited) } @spans
          : @spans;
        $finding->{anchor} = (defined $cited ? "moved from $cited" : "line from quote")
          . (@spans > 1 ? ", quote at " . scalar(@spans) . " places" : '');
        $finding->{line} = $best->[0];
      }
    }
  }
  print $codec->encode($finding), "\n";
}

sub distance {
  my ($span, $cited) = @_;
  return $cited < $span->[0] ? $span->[0] - $cited : $cited - $span->[1];
}
