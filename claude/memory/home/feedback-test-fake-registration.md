---
name: feedback-test-fake-registration
description: In integration-test setup files, declare each fake as a local variable with the others, register it from that variable, and add no comments
metadata:
  type: feedback
---

When you add a test fake to an integration-test setup file, declare it as a local variable at the top, next to the other `var fakeX = new FakeX();` lines. Then register it from that variable, for example `services.AddSingleton<IFoo>(fakeFoo);`. Do not register it inline with `new FakeFoo()`, and do not add a comment per registration.

**Why:** The user corrected exactly this in a commit. They want the same form as the other fakes in the file, and these files have no comments.

**How to apply:** Copy the form of the fakes around the new one: one declaration line, one registration line, no comment.
