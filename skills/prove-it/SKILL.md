---
name: prove-it
description: Check that finished work really works before saying so. Use before claiming something is done, fixed or passing, and before opening or approving a pull request.
---

# Prove it

A claim needs evidence that would have looked different if the claim were false.

1. **Write down the claim.** "The export works in Safari", not "the code looks right". Take the claims from what the user asked for, one for each thing they need to be true.
2. **Pick a check that could fail.** Run the real thing the way its user would. Reading the code, or a test that mocks the part you changed, doesn't count.
3. **See it fail first, when you can.** For a bug, reproduce it without the fix. For a new test, break the code and confirm the test notices.
4. **Run it now.** A result from before your last edit is out of date.
5. **Try to break it.** Pick the two or three likeliest: empty input, a second run, no network, no permission, a very large input.
6. **Read the whole diff** as a reviewer would. Remove leftovers.

Then report each claim in one of three ways:

- **Verified:** what you ran and what it showed
- **Failed:** the output, and what you think it means
- **Not checked:** why, and how someone could check it

Never move something from the third group to the first because it is probably fine.
