---
name: class-metadata-newer-os-types
description: A class (even nested in an @available type) that stores an iOS 18-only type crashes xctest on 17.5 at load; type-erase the field
metadata:
  type: project
---

On the 17.5 simulator `xctest` dies with "Early unexpected exit… segv while preparing to run tests" when the library contains a `class` whose stored property has a type newer than the runtime (e.g. `ScrollPosition`, iOS 18), even if the class is nested in an `@available(iOS 18, *)` struct and never created: the ObjC runtime realizes every class at load (`objc_copyClassList`) and needs the field's metadata. Structs/enums with such fields are fine until used.

**Why:** hit in M6 s3 (`NativePositionBridge.Cache`), committed once and broke 17.5 test loading for a few minutes; see [[shared-checkout-verify-in-worktree]] for why it only showed on the second OS.

**How to apply:** store newer-OS values in classes as `Any?` and cast under `#available`; always run at least the touched suites on 17.5 before committing code that mentions an iOS 18+ type.
