# Phrasings (verbatim from rjk, 2011 to 2025)

Reuse the shape, not the exact sentence. Quotes lead with the situation.

## Review comment, teaching the rule
- "One thing to note here: calling `.Result` **blocks** the current thread until the task completes. Instead, use `await` to asynchronously wait for the task to complete without blocking the thread."
- "When possible, return early from a function/method."
- "Annotations apply to the method they're above. In this case, you moved `Verify` into its own method (good!) but that annotation is now applying to it instead of `Run`."
- "`private` methods can return concrete types (instead of interfaces.) This can lead to better performance. Interfaces are useful for `public` methods as we cannot know who is calling us, but with a `private` method we control all the callers."
- "`Array.sort` expects the comparer function to return positive, zero, or negative. We can use subtraction on the dates."
- "If `a` is greater than `b`, it's positive, else it's negative, which is the same as your explicit compare and return lines."
- "In general, I find it easier to understand the main purpose of a piece of code if error handling is dealt with early with an \"early return.\""
- "You should look into a library to properly handle decimal amounts in JavaScript as relying on 64-bit floating point will not always work when dealing with money." Then two links.

## Review comment, tying to the bigger picture
- "This is a good example of our discussion on where to place the logic (frontend or backend.) In this case, it would have been better to put the logic for summation in the backend and returned the result rather than streaming all the records and performing the summation in the frontend."
- "Let's be consistent and use `is not null` like you did earlier."
- "I think we should come back to the `ConvertToList` functionality as using JSON to convert types seem super inefficient."

## Review comment, questions
- "**question**: why is this needed? I'm unclear why this is necessary? If `value` is truthy, use it; otherwise, set it to `null`. What issue is this guarding against?"
- "It's a bit unclear to me what this function returns. When `list` is an array, what's the returned value? And when `list` is *not* an array, what's returned?"
- "Can you confirm that this change will not break the application. I don't _think_ it should but let me know."
- "thought: promote local function to regular function? ... I'm not sure it improves readability. ... But! If we think using a local-method is preferable, I wonder if moving it to the top of the `Run` method makes it easier to understand?"

## Review comment, hard issue
- "issue: hard-coded private key" as the title, then: "As a matter of security, we should not have a hard-coded signing key in our source code. Store as an environmental variable that is injected into the running application."
- "Please remove this. It has hard-coded paths to your user directory. 😆"
- "**polish:** Let's not leave commented out code."

## Review summary
- "Looks good! 🚀"
- "Only a couple of changes! 😄 The rest looks good!"
- "Looking good. A few questions/suggestions."
- "Looks mostly good to me! 👍🏻 Only a couple of issues and then you should be good to merge."
- "Looks good! I have a few comments for the future, but great job!"
- "There are a few areas that need to be addressed. I've marked a few instances, but be sure to correct the pattern throughout the PR (for example, the `is not null` style.)"

## Thread replies
- Reviewer: "Good catch! It does not! Pushing an update." / "I changed this in <sha>"
- Author: "I rebased and addressed the conflicts. Should be ready to merge again. 👍🏻" / "Updated the code to merge into `main` as the old code would not merge cleanly." / "Bump! 😄"
- Author to reviewer: "Please review and once you're comfortable with the changes, merge and close. Let me know if you have any questions!"
- Author, risk: "Can you look at this SQL and make sure I'm not doing anything stupid? 😄 My testing seems to indicate it's giving me what I want."
- Author, size: "It's a long PR (sorry), but the bulk is mechanical refactoring to call `GetSqlResultAsJsonAsync` with the stored procedure's name and parameters." / "Likely easiest to review by commit." then a numbered list.

## PR body
- "Fetching a user by their id is not the responsibility of `UserController`. As it was a static method anyway, move into a new `UserService` static class and update the callers. In addition, make the method fully async."
- "Lean on the type system to eliminate classes of warnings while leveraging [Dapper](link) for mapping SQL results into C# data records." ... "Before: 66 warnings. After: 0 warnings."
- "Rather than hard-coding the year select options, calculate the list of options based on the current year and include the previous five years. Now we don't need to update the code every year to add in the current year."
- "P44 requested that we send additional event types for status updates. These include:" then a bullet list (arrival, departure, delivered).
- "Using `findIndex` assumes that each item is only present in the list _once_, which I believe is correct, but you'll want to verify."
- "Still need to test on device, but seems to work in the simulator."
- "NOTE: This assumes that we will only ever receive ONE matching tracking number from Transporeon. We're always going to use the first number."
- "(Long term, it would be better to use `dotnet user-secrets` but that's a problem for another day.)"
- "The unit tests were created *before* converting to `StringBuilder` to establish a baseline thus preventing regressions."
- Frames: "Rather than X, do Y." "Instead," "Previously," "As such," "In addition," "Per <linked doc>," "The goal is to..." "Required for..."
- Footers: "Replaces PR #230." "Resolves issue #196" "Resolves: Clickup <id>" "Refs: <link>" "BREAKING CHANGE: Specify `MCLEOD_API_TOKEN` environment variable in all deployed environments."
