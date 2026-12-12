import UIKit
import XCTest

final class YarmsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPrivacyPolicyIsBundledAndDismissesToLibrary() throws {
        let app = isolatedApp()
        app.launch()
        let privacy = app.buttons["privacyPolicyButton"]
        XCTAssertTrue(privacy.waitForExistence(timeout: 5), "Privacy must be accessible before saving a workout")
        privacy.tap()
        let policy = app.staticTexts["privacyPolicyText"]
        XCTAssertTrue(policy.waitForExistence(timeout: 5), "The bundled policy must open without a web request")
        XCTAssertTrue(policy.label.contains("TikTok and network requests"), "The policy must disclose the embedded player")
        XCTAssertTrue(policy.label.contains("Exports are unencrypted JSON"), "The policy must disclose backup contents")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Bundled privacy policy"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.buttons["closePrivacyPolicyButton"].tap()
        XCTAssertTrue(policy.waitForNonExistence(timeout: 5), "Done must dismiss the privacy sheet")
        XCTAssertTrue(privacy.isHittable, "Closing privacy must return to the usable library")
    }

    @MainActor
    func testManualMetadataRetryPreservesSavedWorkout() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let retry = app.buttons["retryWorkoutDetailsButton"]
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: retry)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 5), .completed)
        retry.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Retry must preserve the saved identity and source")
        app.terminate()
        app.launch()
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Retry must preserve the durable workout")
    }

    @MainActor
    func testPasteSearchPlayerLayoutAndNotesPersistence() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        if !row.waitForExistence(timeout: 10) {
            XCTFail("The pasted link should appear in the library. \(app.debugDescription)")
            return
        }
        XCTAssertTrue(row.label.contains(videoID),
                      "A workout without TikTok metadata should retain its unique video link in the row label")

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.exists, "Search should appear after a workout is saved")
        search.tap()
        search.typeText(videoID)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The saved link should be searchable")
        row.tap()

        let back = app.buttons["skipBackwardButton"]
        let fallback = app.buttons["openInTikTokButton"]
        XCTAssertTrue(app.staticTexts["workoutHeading"].waitForExistence(timeout: 5),
                      "The player should show the workout heading above the video")
        XCTAssertTrue(back.waitForExistence(timeout: 10), "The workout should show playback controls")
        XCTAssertEqual(back.label, "Back 10 seconds", "Playback defaults to ten seconds before selecting another interval")
        XCTAssertEqual(app.buttons["skipForwardButton"].label, "Forward 10 seconds")
        XCTAssertTrue(fallback.exists, "The workout should offer Open in TikTok")
        XCTAssertTrue(fallback.isHittable, "Open in TikTok should remain visible at the bottom")
        XCTAssertLessThanOrEqual(back.frame.width, 56, "Playback buttons should stay compact")
        XCTAssertGreaterThan(fallback.frame.width, app.frame.width * 0.75,
                             "Open in TikTok should span the content width")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Portrait player, compact controls, and bottom TikTok action"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        let notes = app.buttons["Notes (optional)"]
        app.swipeUp()
        app.swipeUp()
        notes.tap()
        let editor = app.textViews["Workout notes"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "Opening Notes should reveal its editor")
        let note = "UI test: three rounds"
        editor.tap()
        editor.typeText(note)
        let typedValue = editor.value as? String
        XCTAssertTrue(typedValue?.contains(note) == true,
                      "Typing should update the notes editor; observed \(String(describing: typedValue))")
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Notes should offer a keyboard Done control")
        done.tap()
        app.buttons["Save notes"].tap()
        let savedNote = app.staticTexts["noteSaveConfirmation"]
        XCTAssertTrue(savedNote.waitForExistence(timeout: 5),
                      "Saving notes should show a persistent inline confirmation")
        XCTAssertEqual(savedNote.label, "Saved on this device")
        try assertFeedbackPassesContrastAudit(savedNote, message: "Saved on this device", in: app)
        let savedNotesScreenshot = XCTAttachment(screenshot: app.screenshot())
        savedNotesScreenshot.name = "Notes with persistent save confirmation"
        savedNotesScreenshot.lifetime = .keepAlways
        add(savedNotesScreenshot)

        editor.tap()
        let addition = " plus mobility"
        editor.typeText(addition)
        XCTAssertFalse(app.staticTexts["Saved on this device"].exists,
                       "Editing after a save should clear the previous confirmation")
        XCTAssertTrue((editor.value as? String)?.contains(addition) == true,
                      "The edited note should contain the added text")
        let editedNote = (editor.value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        done.tap()
        app.buttons["Save notes"].tap()
        XCTAssertTrue(savedNote.waitForExistence(timeout: 5),
                      "Saving the edited note should confirm it again")

        app.terminate()
        app.launch()
        let reopenedRow = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(reopenedRow.waitForExistence(timeout: 10), "The saved workout should survive app relaunch")
        reopenedRow.tap()
        XCTAssertTrue(fallback.waitForExistence(timeout: 5), "Reopening should display the workout screen")
        app.swipeUp()
        app.swipeUp()
        let reopenedEditor = app.textViews["Workout notes"]
        if !reopenedEditor.exists {
            let notesButton = app.buttons["Notes (optional)"]
            XCTAssertTrue(notesButton.waitForExistence(timeout: 5), "Reopening should keep Notes available")
            notesButton.tap()
        }
        XCTAssertTrue(reopenedEditor.waitForExistence(timeout: 5), "Opening Notes again should reveal its editor")
        let reopenedValue = reopenedEditor.value as? String
        XCTAssertTrue(reopenedValue?.contains(note) == true,
                      "A saved note should survive app relaunch; observed \(String(describing: reopenedValue))")
        XCTAssertEqual(reopenedValue, editedNote,
                       "The complete resaved edit should survive app relaunch with normal whitespace trimming")
    }

    @MainActor
    func testPasteConfirmationAndErrorState() throws {
        try exercisePasteConfirmation(reduceMotion: false)
    }

    @MainActor
    func testPasteConfirmationAndErrorStateWithReduceMotion() throws {
        try exercisePasteConfirmation(reduceMotion: true)
    }

    @MainActor
    func testWorkoutCompletionRequiresFinishAndPreservesDraftNotes() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()

        let title = app.staticTexts["workoutCompletionTitle"]
        XCTAssertTrue(app.staticTexts["workoutHeading"].waitForExistence(timeout: 5))
        XCTAssertFalse(title.exists, "Opening a saved workout should not imply it was completed")

        let notes = app.buttons["Notes (optional)"]
        scrollUntilHittable(notes, in: app)
        XCTAssertTrue(notes.isHittable, "Notes should be reachable below the player")
        notes.tap()
        let editor = app.textViews["Workout notes"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        let draft = "Unsaved completion draft"
        editor.tap()
        editor.typeText(draft)
        XCTAssertTrue((editor.value as? String)?.contains(draft) == true)
        let keyboardDone = app.buttons["Done"]
        XCTAssertTrue(keyboardDone.waitForExistence(timeout: 5))
        keyboardDone.tap()

        let finish = app.buttons["finishWorkoutButton"]
        scrollFinishAbovePlaybackTray(in: app)
        XCTAssertTrue(finish.waitForExistence(timeout: 5), "Log workout should be reachable above Notes")
        XCTAssertTrue(finish.isHittable)
        finish.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5),
                      "Only an explicit Log workout tap should open the completion sheet")
        XCTAssertEqual(title.label, "Good Job BUNS!")
        let message = app.staticTexts["Logged for today in Workout History."]
        XCTAssertTrue(message.waitForExistence(timeout: 5))
        let completionDone = app.buttons["workoutCompletionDoneButton"]
        XCTAssertTrue(completionDone.waitForExistence(timeout: 5))
        assertCompletionCopyIsVisible(title: title, message: message, above: completionDone, in: app)
        try app.performAccessibilityAudit(for: .contrast)
        let sheetScreenshot = XCTAttachment(screenshot: app.screenshot())
        sheetScreenshot.name = "BUNS workout completion"
        sheetScreenshot.lifetime = .keepAlways
        add(sheetScreenshot)

        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(title.waitForExistence(timeout: 5),
                      "Returning to the app should preserve the completion sheet")
        XCTAssertTrue(completionDone.isHittable,
                      "The looping artwork must leave Done immediately reachable after resume")
        completionDone.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5), "Done should dismiss the completion sheet")
        XCTAssertTrue(app.staticTexts["workoutHeading"].exists,
                      "Dismissing completion should keep the workout open")
        scrollUntilHittable(editor, in: app)
        XCTAssertTrue((editor.value as? String)?.contains(draft) == true,
                      "The completion sheet should preserve unsaved notes in the editor")

        scrollFinishAbovePlaybackTray(in: app)
        finish.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5),
                      "A second explicit Log workout tap should reopen the sheet")
        title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1,
                   thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        XCTAssertTrue(title.waitForNonExistence(timeout: 5),
                      "The completion sheet should also support native swipe dismissal")
    }

    @MainActor
    func testVoiceOverCompletionRestoresFocusToFinish() throws {
        #if compiler(>=6.4)
        guard #available(iOS 27.0, *) else {
            throw XCTSkip("Native VoiceOver navigation testing requires iOS 27.")
        }
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        // XCTest teardown also runs after a fatal assertion; Swift defer alone
        // cannot restore a device setting when XCTest aborts the test method.
        addTeardownBlock {
            try await MainActor.run {
                let service = XCUIDevice.shared.voiceOverService
                if wasEnabled { try service.enable() } else { try service.disable() }
            }
        }
        if wasEnabled { try voiceOver.disable() }

        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        scrollFinishAbovePlaybackTray(in: app)

        try voiceOver.enable()
        let finish = app.buttons["finishWorkoutButton"]
        // Navigate with VoiceOver's supported focus commands. Synthesized taps
        // do not guarantee an accessibility focus or a speech event.
        var invokingSpeech: [String] = []
        for _ in 0..<24 {
            invokingSpeech.append(try voiceOver.moveForward().utterance)
            if invokingSpeech.last?.contains("Log workout") == true { break }
        }
        XCTAssertTrue(invokingSpeech.last?.contains("Log workout") == true,
                      "Native navigation should reach Log workout before activation: \(invokingSpeech)")
        finish.doubleTap()

        let title = app.staticTexts["workoutCompletionTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        // Start traversal at a known element; iOS may remember the last focused
        // sheet element between test runs.
        title.tap()
        var speech = [try voiceOver.currentSpeech().utterance]
        for _ in 0..<8 {
            if speech.last?.contains("Done") == true { break }
            speech.append(try voiceOver.moveForward().utterance)
        }
        let headlineIndex = try XCTUnwrap(speech.firstIndex { $0.contains("Good Job BUNS!") }, "Speech: \(speech)")
        let messageIndex = try XCTUnwrap(speech.firstIndex { $0.contains("Logged for today in Workout History") }, "Speech: \(speech)")
        let doneIndex = try XCTUnwrap(speech.firstIndex { $0.contains("Done") }, "Speech: \(speech)")
        XCTAssertLessThan(headlineIndex, messageIndex)
        XCTAssertLessThan(messageIndex, doneIndex)
        XCTAssertFalse(speech.contains { $0.contains("Notes (optional)") || $0.contains("Open in TikTok") },
                       "VoiceOver navigation must stay inside the completion sheet")

        app.buttons["workoutCompletionDoneButton"].doubleTap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5))
        var restoredSpeech = ""
        let focusReturned = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            restoredSpeech = (try? voiceOver.currentSpeech().utterance) ?? ""
            return restoredSpeech.contains("Log workout")
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [focusReturned], timeout: 5), .completed,
                      "Dismissal should restore the invoking control, not restart navigation: \(restoredSpeech)")
        #else
        throw XCTSkip("Native VoiceOver navigation testing requires Xcode 27 / Swift 6.4.")
        #endif
    }

    @MainActor
    func testWorkoutCompletionAtMaximumTextWithReduceMotion() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        app.terminate()
        app.launchArguments += ["-YarmsUITestReduceMotion",
                                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()

        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        guard tapVisibleLibraryRow(row, in: app) else { return }
        guard app.staticTexts["workoutHeading"].waitForExistence(timeout: 10) else {
            XCTFail("Tapping the visible workout row should open its detail before testing completion")
            return
        }
        let title = app.staticTexts["workoutCompletionTitle"]
        XCTAssertFalse(title.exists, "Loading a workout should not open completion")

        let finish = app.buttons["finishWorkoutButton"]
        scrollFinishAbovePlaybackTray(in: app)
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        XCTAssertTrue(finish.isHittable, "Log workout should remain reachable at maximum text size")
        finish.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Good Job BUNS!")
        XCTAssertTrue(title.isHittable,
                      "The completion headline should remain visible at maximum text size")
        let message = app.staticTexts["Logged for today in Workout History."]
        XCTAssertTrue(message.waitForExistence(timeout: 5))
        let completionDone = app.buttons["workoutCompletionDoneButton"]
        XCTAssertTrue(completionDone.waitForExistence(timeout: 5))
        XCTAssertTrue(completionDone.isHittable,
                      "The sheet's Done action should remain reachable at maximum text size")
        assertCompletionCopyIsVisible(title: title, message: message, above: completionDone, in: app)
        try app.performAccessibilityAudit(for: .contrast)
        let sheetScreenshot = XCTAttachment(screenshot: app.screenshot())
        sheetScreenshot.name = "BUNS completion large text reduced motion"
        sheetScreenshot.lifetime = .keepAlways
        add(sheetScreenshot)
        completionDone.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5),
                      "Done should dismiss completion at maximum text size")
        XCTAssertTrue(app.staticTexts["workoutHeading"].exists,
                      "Dismissing completion should remain on the workout")
    }

    @MainActor
    func testBackupMenuShowsExportAndRestoreActions() throws {
        let app = isolatedApp()
        app.launch()
        let backup = app.buttons["Backup and restore"]
        XCTAssertTrue(backup.waitForExistence(timeout: 10), "The library should expose Backup and restore")
        backup.tap()
        XCTAssertTrue(app.buttons["Export backup"].waitForExistence(timeout: 5),
                      "The backup menu should offer Export")
        XCTAssertTrue(app.buttons["Restore backup"].exists, "The backup menu should offer Restore")
    }

    @MainActor
    func testFolderOnlyLibraryAllowsBackupExport() throws {
        let app = isolatedApp()
        app.launch()
        app.buttons["newFolderButton"].tap()
        let editor = app.alerts["New folder"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "An empty library should allow a folder")
        editor.textFields["Folder name"].tap()
        editor.textFields["Folder name"].typeText("Yoga")
        editor.buttons["Create"].tap()

        app.buttons["Backup and restore"].tap()
        let export = app.buttons["Export backup"]
        XCTAssertTrue(export.waitForExistence(timeout: 5), "Backup should remain visible")
        XCTAssertTrue(export.isEnabled, "A folder-only library should be exportable")
    }

    @MainActor
    func testPasteStaysAvailableWhenSearchHasNoMatches() throws {
        let app = isolatedApp()
        _ = pasteUniqueWorkout(into: app)

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5), "A saved workout should expose search")
        search.tap()
        search.typeText("no-workout-matches-this-search")

        XCTAssertTrue(app.staticTexts["No matching workouts"].waitForExistence(timeout: 5),
                      "The unique query should produce no results")
        let paste = app.buttons["noMatchesPasteLinkButton"]
        XCTAssertTrue(paste.waitForExistence(timeout: 5), "Paste should remain in the zero-result state")
        XCTAssertTrue(paste.isEnabled, "A zero-result search should still offer Paste")
    }

    @MainActor
    func testCreateFolderAndMoveSavedWorkout() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The shared link should appear before filing")

        app.buttons["newFolderButton"].tap()
        let editor = app.alerts["New folder"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "New folder should open a name editor")
        let name = editor.textFields["Folder name"]
        name.tap()
        name.typeText("Leg day")
        editor.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["This folder is empty"].waitForExistence(timeout: 5),
                      "A newly created folder should start empty")

        let unfiled = app.buttons["folder-unfiled"]
        XCTAssertTrue(unfiled.waitForExistence(timeout: 5), "Unfiled should be available when it contains a workout")
        unfiled.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The unfiled workout should appear in its filter")
        row.swipeLeft()
        app.buttons["Move"].tap()
        let destination = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "moveToFolder-")
        ).firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 5), "Move should list the new folder")
        XCTAssertTrue(destination.label.contains("Leg day"), "The destination should have the entered name")
        destination.tap()

        let filedChip = app.buttons["Leg day, 1 workout"]
        XCTAssertTrue(filedChip.waitForExistence(timeout: 5), "The folder count should update after moving")
        XCTAssertTrue(app.buttons["folder-all"].isSelected,
                      "Filing the last unfiled workout should reset the active filter to All")
        filedChip.tap()
        XCTAssertTrue(filedChip.isSelected, "The active folder should announce its selected state")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The folder should show its filed workout")
        let libraryScreenshot = XCTAttachment(screenshot: app.screenshot())
        libraryScreenshot.name = "Library save action, folders, and filed workout card"
        libraryScreenshot.lifetime = .keepAlways
        add(libraryScreenshot)
        XCTAssertFalse(app.buttons["folder-unfiled"].exists,
                       "Filing the last unfiled workout should hide the empty Unfiled filter")
    }

    @MainActor
    func testLargeTextFolderPickerKeepsLibraryActionsReachable() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)

        app.buttons["newFolderButton"].tap()
        let editor = app.alerts["New folder"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        let name = editor.textFields["Folder name"]
        name.tap()
        name.typeText("Longer strength sessions")
        editor.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["This folder is empty"].waitForExistence(timeout: 5),
                      "The test folder should be saved before relaunching with large text")

        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()

        let picker = app.buttons["folderPickerButton"]
        scrollFolderPickerIntoView(picker, in: app)
        XCTAssertTrue(picker.waitForExistence(timeout: 10),
                      "Large text should offer a labeled folder picker")
        XCTAssertTrue(picker.isHittable, "The folder picker should remain reachable at large text")
        picker.tap()
        XCTAssertTrue(app.staticTexts["Choose folder"].waitForExistence(timeout: 5),
                      "The picker should identify the folder choice")
        let folder = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "folder-")
        ).matching(NSPredicate(format: "label CONTAINS %@", "Longer strength sessions")).firstMatch
        XCTAssertTrue(folder.waitForExistence(timeout: 5), "The named folder should be listed")
        XCTAssertTrue(folder.label.contains("0 workouts"), "An empty folder should announce its count")
        folder.tap()
        let emptyFolder = app.staticTexts["This folder is empty"]
        scrollUntilHittable(emptyFolder, in: app)
        XCTAssertTrue(emptyFolder.waitForExistence(timeout: 5),
                      "Selecting the empty folder should filter the library")

        scrollFolderPickerIntoView(picker, in: app, towardTop: true)
        picker.tap()
        XCTAssertTrue(folder.waitForExistence(timeout: 5))
        XCTAssertTrue(folder.isSelected, "The picker should announce the selected folder")
        let all = app.buttons["folder-all"]
        XCTAssertTrue(all.waitForExistence(timeout: 5))
        XCTAssertTrue(all.label.contains("1 workout"), "The All option should announce a singular count")
        all.tap()
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        scrollUntilHittable(row, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Selecting All should restore the saved workout")

        let search = app.searchFields.firstMatch
        scrollUntilHittable(search, in: app, towardTop: true)
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertTrue(search.isHittable)
        search.tap()
        search.typeText("no-workout-matches-this-search")
        let submitSearch = app.keyboards.buttons["Search"]
        XCTAssertTrue(submitSearch.waitForExistence(timeout: 5),
                      "The search keyboard should offer a way to dismiss it")
        submitSearch.tap()
        let noMatches = app.staticTexts["No matching workouts"]
        scrollUntilHittable(noMatches, in: app)
        XCTAssertTrue(noMatches.waitForExistence(timeout: 5))
        let paste = app.buttons["noMatchesPasteLinkButton"]
        scrollUntilHittable(paste, in: app, towardTop: true)
        XCTAssertTrue(paste.waitForExistence(timeout: 5),
                      "A zero-result search should still expose Paste at large text")

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Large text library with zero results and Paste action"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertTrue(paste.isHittable, "Paste should remain reachable at large text")

        paste.tap()
        let confirmation = app.staticTexts["librarySaveConfirmation"]
        scrollUntilHittable(confirmation, in: app)
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5),
                      "Large text should keep a paste result readable")
        XCTAssertEqual(confirmation.label, "Already in your library.")
        XCTAssertTrue(confirmation.isHittable, "The complete result should be reachable at large text")
        // A partially visible label can be hittable. Scroll its complete frame into view;
        // native search can hide the navigation bar, so use the app's visible bounds.
        app.swipeDown()
        XCTAssertTrue(app.frame.contains(confirmation.frame),
                      "The complete wrapped result should scroll onto the screen")
        let feedbackScreenshot = XCTAttachment(screenshot: app.screenshot())
        feedbackScreenshot.name = "Large text with inline paste feedback"
        feedbackScreenshot.lifetime = .keepAlways
        add(feedbackScreenshot)
    }

    @MainActor
    func testDeleteFromLibraryRequiresConfirmation() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))

        row.swipeLeft()
        let delete = app.buttons["deleteWorkoutSwipeButton"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "A library row should expose Delete")
        delete.tap()
        let alert = app.alerts["Delete saved workout?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Cancel"].tap()
        XCTAssertFalse(alert.exists, "Cancel should close the delete confirmation")
        XCTAssertTrue(row.exists, "Cancel should keep the saved workout")

        if !delete.exists { row.swipeLeft() }
        delete.tap()
        alert.buttons["Delete workout"].tap()
        XCTAssertTrue(app.staticTexts["No workouts yet"].waitForExistence(timeout: 5))
        XCTAssertFalse(row.exists, "Confirming should remove the library row")
    }

    @MainActor
    func testDeleteFromWorkoutReturnsToLibrary() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()

        let delete = app.buttons["deleteWorkoutDetailButton"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "The workout screen should expose Delete")
        delete.tap()
        let alert = app.alerts["Delete saved workout?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Delete workout"].tap()

        XCTAssertTrue(app.staticTexts["No workouts yet"].waitForExistence(timeout: 5),
                      "Deleting from the workout screen should return to the empty library")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["No workouts yet"].waitForExistence(timeout: 10),
                      "A deleted workout should stay gone after relaunch")
    }

    @MainActor
    func testNameWorkoutAfterSavingAndFindItAfterRelaunch() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let nameButton = app.buttons["nameSavedWorkoutButton"]
        XCTAssertTrue(nameButton.waitForExistence(timeout: 5), "A new save should offer to name the workout")
        nameButton.tap()

        let dialog = app.alerts["Rename workout"]
        XCTAssertTrue(dialog.waitForExistence(timeout: 5))
        let name = dialog.textFields["Workout name"]
        XCTAssertTrue(name.exists, "The rename dialog should expose the name field")
        name.tap()
        if let value = name.value as? String, !value.isEmpty, value != name.placeholderValue {
            name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: value.count))
        }
        let newName = "Saturday Core Circuit"
        name.typeText(newName)
        dialog.buttons["Save"].tap()
        XCTAssertTrue(dialog.waitForNonExistence(timeout: 5))
        let renamedRow = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)")
            .matching(NSPredicate(format: "label CONTAINS %@", newName)).firstMatch
        XCTAssertTrue(renamedRow.waitForExistence(timeout: 5), "The library should reflect the saved name")

        app.terminate()
        app.launch()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText(newName)
        XCTAssertTrue(renamedRow.waitForExistence(timeout: 5), "The new name should persist and be searchable")
    }

    @MainActor
    func testRepeatedWorkoutLogsAppearingInHistoryPreserveTheSavedWorkout() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        guard tapVisibleLibraryRow(row, in: app) else { return }

        let heading = app.staticTexts["workoutHeading"]
        XCTAssertTrue(heading.waitForExistence(timeout: 5))
        let workoutName = heading.label
        let logButton = app.buttons["finishWorkoutButton"]
        let done = app.buttons["workoutCompletionDoneButton"]
        for _ in 0..<2 {
            scrollFinishAbovePlaybackTray(in: app)
            XCTAssertEqual(logButton.label, "Log workout")
            logButton.tap()
            XCTAssertTrue(done.waitForExistence(timeout: 5), "Logging should confirm a completed workout")
            done.tap()
            XCTAssertTrue(done.waitForNonExistence(timeout: 5))
        }

        app.terminate()
        app.launch()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The original workout should stay available after logging")
        let history = app.buttons["workoutHistoryButton"]
        XCTAssertTrue(history.waitForExistence(timeout: 5), "The library should offer workout history")
        history.tap()
        let entries = app.descendants(matching: .any).matching(identifier: "workoutHistoryEntry")
        XCTAssertTrue(entries.firstMatch.waitForExistence(timeout: 5), "History should initially show today")
        XCTAssertEqual(entries.count, 2, "Separate logs of the same workout should appear on today's date")
        for entry in entries.allElementsBoundByIndex {
            XCTAssertTrue(entry.label.contains(workoutName), "History should identify the completed workout")
        }

        let todayLabel = Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
        let today = app.buttons[todayLabel]
        XCTAssertTrue(today.isSelected)
        XCTAssertEqual(today.value as? String, "2 workouts")
        app.buttons["Previous month"].tap()
        XCTAssertTrue(app.staticTexts["No workouts logged for this day."].waitForExistence(timeout: 5))
        XCTAssertFalse(entries.firstMatch.exists, "Other dates should not show today's logs")
        app.buttons["Next month"].tap()
        XCTAssertTrue(entries.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(entries.count, 2, "Returning to this month should restore today's entries")
    }

    @MainActor
    func testPlaybackSkipSettingPersistsAndChangesBothControls() throws {
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        choosePlaybackSkipInterval(5, in: app)
        app.terminate()
        app.launch()

        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        guard tapVisibleLibraryRow(row, in: app) else { return }
        let forward = app.buttons["skipForwardButton"]
        let backward = app.buttons["skipBackwardButton"]
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: forward)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        XCTAssertEqual(forward.label, "Forward 5 seconds")
        XCTAssertEqual(backward.label, "Back 5 seconds")

        forward.tap()
        XCTAssertTrue(app.staticTexts["0:05 / 2:00"].waitForExistence(timeout: 5),
                      "The forward button should send a five-second seek to the player")
        backward.tap()
        XCTAssertTrue(app.staticTexts["0:00 / 2:00"].waitForExistence(timeout: 5),
                      "The backward button should send a five-second rewind to the player")

        app.terminate()
        app.launch()
        choosePlaybackSkipInterval(10, in: app)
    }

    @MainActor
    func testIPadLibraryAndPlayerFitBothOrientations() throws {
        try requireIPadAndRestoreOrientation()
        XCUIDevice.shared.orientation = .portrait
        let app = isolatedApp()
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        scrollUntilHittable(row, in: app)
        XCTAssertTrue(row.isHittable, "The iPad library should show the exact saved fixture link")
        attachScreenshot("iPad portrait library")
        guard tapVisibleLibraryRow(row, in: app) else { return }
        assertIPadPlayerFits(app, landscape: false)

        XCUIDevice.shared.orientation = .landscapeLeft
        assertIPadPlayerFits(app, landscape: true)

        app.terminate()
        app.launch()
        let paste = app.buttons["libraryPasteLinkButton"]
        XCTAssertTrue(paste.waitForExistence(timeout: 5))
        XCTAssertTrue(paste.isHittable, "Paste should be reachable in landscape")
        XCTAssertTrue(app.buttons["workoutHistoryButton"].isHittable, "History should be reachable in landscape")
        scrollUntilHittable(row, in: app)
        XCTAssertTrue(row.isHittable, "The landscape library should display the same workout")
        attachScreenshot("iPad landscape library")
    }

    @MainActor
    func testIPadFullscreenPlayback() throws {
        try requireIPadAndRestoreOrientation()
        XCUIDevice.shared.orientation = .portrait
        let app = isolatedApp()
        app.launchArguments += ["-yarms.playbackSkipInterval", "10"]
        let videoID = pasteUniqueWorkout(into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        guard tapVisibleLibraryRow(row, in: app) else { return }

        let forward = app.buttons["skipForwardButton"]
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: forward)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        forward.tap()
        XCTAssertTrue(app.staticTexts["0:10 / 2:00"].waitForExistence(timeout: 5))
        let nativePlay = nativePlaybackToggle("Play", in: app)
        XCTAssertNotNil(nativePlay, "The fixture should be paused before expanding")
        nativePlay?.tap()
        XCTAssertNotNil(nativePlaybackToggle("Pause", in: app), "Playback should start before expanding")

        // The WebKit document itself must survive, even if the controller still reports playing.
        let playing = playerViewport(in: app).staticTexts["Preview playing"].firstMatch
        XCTAssertTrue(playing.waitForExistence(timeout: 5))
        let enter = app.buttons["enterFullscreenButton"]
        XCTAssertTrue(enter.waitForExistence(timeout: 5), "iPad playback needs an always available fullscreen action")
        XCTAssertTrue(enter.isHittable, "The fullscreen action should be reachable beside the video")
        enter.tap()
        assertExpandedPlayerFits(app, landscape: false)
        XCTAssertTrue(playing.exists, "Expanding should preserve the playing web document")
        XCTAssertFalse(app.buttons["openInTikTokButton"].exists, "Fullscreen should hide the workout tray")
        XCTAssertFalse(app.staticTexts["workoutHeading"].exists, "Fullscreen should hide the workout heading")

        XCUIDevice.shared.orientation = .landscapeLeft
        assertExpandedPlayerFits(app, landscape: true)
        let exit = app.buttons["exitFullscreenButton"]
        XCTAssertTrue(exit.isHittable, "The expanded player needs a visible exit action after rotation")
        exit.tap()
        assertIPadPlayerFits(app, landscape: true)
        XCTAssertTrue(app.staticTexts["0:10 / 2:00"].waitForExistence(timeout: 5),
                      "Expanding and rotating should preserve the playback position")
        XCTAssertTrue(playing.exists, "Rotation and exit should keep the same web document")
        let pause = try XCTUnwrap(nativePlaybackToggle("Pause", in: app))
        pause.tap()
        let paused = playerViewport(in: app).staticTexts["Preview paused"].firstMatch
        XCTAssertTrue(paused.waitForExistence(timeout: 5))
        enter.tap()
        assertExpandedPlayerFits(app, landscape: true)
        XCTAssertTrue(paused.exists, "Entering fullscreen in landscape should preserve pause")
        exit.tap()
        XCTAssertTrue(enter.waitForExistence(timeout: 5))
        XCTAssertTrue(paused.exists, "Exiting fullscreen should preserve pause")
    }

    @MainActor
    func testLiveTikTokFullscreenProbeOnIPad() throws {
        guard ProcessInfo.processInfo.environment["YARMS_RUN_LIVE_FULLSCREEN"] == "1" else {
            throw XCTSkip("Opt in with TEST_RUNNER_YARMS_RUN_LIVE_FULLSCREEN=1.")
        }
        try requireIPadAndRestoreOrientation()
        XCUIDevice.shared.orientation = .portrait
        let app = isolatedApp(useFixtures: false)
        let videoID = "6718335390845095173" // TikTok's documented public embed sample.
        pasteWorkout("https://www.tiktok.com/@scout2015/video/\(videoID)", into: app)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)").firstMatch
        guard tapVisibleLibraryRow(row, in: app) else { return }

        XCUIDevice.shared.orientation = .landscapeLeft
        let landscape = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            app.frame.width > app.frame.height
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [landscape], timeout: 10), .completed)
        let viewport = playerViewport(in: app)
        XCTAssertTrue(viewport.waitForExistence(timeout: 10), "Yarms should load the sample into its WebKit viewport")
        let webPlay = viewport.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Play")).firstMatch
        _ = webPlay.waitForExistence(timeout: 8)
        captureFullscreenStage("Before playback", viewport: viewport, app: app)
        exerciseNativeFullscreen(stage: "before playback", viewport: viewport, app: app)
        if viewport.staticTexts["Watch this video on TikTok"].firstMatch.exists && !webPlay.exists {
            throw XCTSkip("TikTok offered its app instead of playback. Yarms expanded and restored the embed.")
        }
        if webPlay.exists && webPlay.isHittable {
            webPlay.tap()
        } else {
            // TikTok's initial overlay is centered on the video and may have no accessibility element.
            viewport.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        let webPause = viewport.buttons["Pause"].firstMatch
        let playing = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            self.nativePlaybackToggle("Pause", in: app) != nil || webPause.exists
        }, object: nil)
        guard XCTWaiter.wait(for: [playing], timeout: 15) == .completed else {
            captureFullscreenStage("TikTok did not start playing", viewport: viewport, app: app)
            throw XCTSkip("The live TikTok sample did not report playing. Fullscreen behavior is inconclusive.")
        }
        captureFullscreenStage("Playing", viewport: viewport, app: app)
        exerciseNativeFullscreen(stage: "playing", viewport: viewport, app: app)

        if let nativePause = nativePlaybackToggle("Pause", in: app) {
            nativePause.tap()
        } else if webPause.exists && webPause.isHittable {
            webPause.tap()
        } else {
            _ = tapFullscreenIfAvailable(stage: "playing", viewport: viewport, app: app)
            throw XCTSkip("The embed indicated playback but neither pause control was reachable. Paused fullscreen is inconclusive.")
        }
        let paused = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            self.nativePlaybackToggle("Pause", in: app) == nil && !webPause.exists
        }, object: nil)
        guard XCTWaiter.wait(for: [paused], timeout: 8) == .completed else {
            captureFullscreenStage("TikTok did not acknowledge pause", viewport: viewport, app: app)
            throw XCTSkip("The live sample did not acknowledge pause. Paused fullscreen is inconclusive.")
        }
        captureFullscreenStage("Paused", viewport: viewport, app: app)
        exerciseNativeFullscreen(stage: "paused", viewport: viewport, app: app)

        if tapFullscreenIfAvailable(stage: "paused", viewport: viewport, app: app) { return }
        // If the control only exists during playback, attempt activation after resuming.
        if let nativePlay = nativePlaybackToggle("Play", in: app), nativePlay.isEnabled {
            nativePlay.tap()
        } else if webPlay.exists && webPlay.isHittable {
            webPlay.tap()
        }
        let resumed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            self.nativePlaybackToggle("Pause", in: app) != nil || webPause.exists
        }, object: nil)
        if XCTWaiter.wait(for: [resumed], timeout: 8) == .completed {
            _ = tapFullscreenIfAvailable(stage: "playing", viewport: viewport, app: app)
        } else {
            captureFullscreenStage("TikTok did not resume", viewport: viewport, app: app)
        }
    }

    @MainActor
    private func choosePlaybackSkipInterval(_ seconds: Int, in app: XCUIApplication) {
        let settings = app.buttons["playbackSettingsButton"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()

        let picker = app.descendants(matching: .any).matching(identifier: "playbackSkipIntervalPicker").firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.tap()
        let option = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "\(seconds) seconds")).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5), "Playback settings should offer \(seconds) seconds")
        option.tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
    }

    @MainActor
    private func requireIPadAndRestoreOrientation() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("This layout check runs on iPad.")
        }
        let originalOrientation = XCUIDevice.shared.orientation
        addTeardownBlock {
            await MainActor.run {
                XCUIDevice.shared.orientation = originalOrientation
            }
        }
    }

    @MainActor
    private func assertIPadPlayerFits(_ app: XCUIApplication, landscape: Bool) {
        let orientation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (app.frame.width > app.frame.height) == landscape
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [orientation], timeout: 10), .completed)
        let viewport = playerViewport(in: app)
        let skip = app.buttons["skipForwardButton"]
        XCTAssertTrue(viewport.waitForExistence(timeout: 10))
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        let fits = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let videoFrame = viewport.frame
            let screenFrame = app.frame.insetBy(dx: -2, dy: -2)
            return videoFrame.width > 0 && screenFrame.contains(videoFrame) &&
                videoFrame.maxY <= skip.frame.minY + 2
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [fits], timeout: 5), .completed,
                       "The complete video viewport must fit above the native playback tray: viewport \(viewport.frame), tray \(skip.frame), app \(app.frame)")
        XCTAssertTrue(skip.isHittable, "Native playback controls should remain reachable")
        XCTAssertTrue(app.buttons["openInTikTokButton"].isHittable, "Open in TikTok should stay reachable")
        attachScreenshot("iPad \(landscape ? "landscape" : "portrait") player")
    }

    @MainActor
    private func assertExpandedPlayerFits(_ app: XCUIApplication, landscape: Bool) {
        let expanded = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let window = app.frame
            let video = self.playerViewport(in: app).frame.intersection(window)
            return (window.width > window.height) == landscape &&
                video.width >= window.width * 0.9 && video.height >= window.height * 0.9
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [expanded], timeout: 10), .completed,
                       "The fullscreen video should fill the iPad in \(landscape ? "landscape" : "portrait"): \(playerViewport(in: app).frame), app \(app.frame)")
        let exit = app.buttons["exitFullscreenButton"]
        XCTAssertTrue(exit.isHittable, "The expanded player needs a visible exit action")
        attachScreenshot("iPad \(landscape ? "landscape" : "portrait") fullscreen player")
    }

    @MainActor
    private func playerViewport(in app: XCUIApplication) -> XCUIElement {
        let identified = app.descendants(matching: .any).matching(identifier: "tiktokPlayerViewport").firstMatch
        return identified.exists ? identified : app.webViews.firstMatch
    }

    @MainActor
    private func nativePlaybackToggle(_ label: String, in app: XCUIApplication) -> XCUIElement? {
        let nativeRowY = app.buttons["skipForwardButton"].frame.midY
        return app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - nativeRowY) < 6 }
    }

    @MainActor
    private func fullscreenButton(in viewport: XCUIElement) -> XCUIElement {
        viewport.buttons.matching(NSPredicate(format: "label MATCHES[c] %@", ".*full[ -]?screen.*")).firstMatch
    }

    @MainActor
    private func tapFullscreenIfAvailable(stage: String, viewport: XCUIElement, app: XCUIApplication) -> Bool {
        let fullscreen = fullscreenButton(in: viewport)
        guard fullscreen.exists && fullscreen.isHittable && fullscreen.isEnabled else {
            XCTContext.runActivity(named: "No tappable fullscreen button while \(stage)") { _ in }
            return false
        }
        fullscreen.tap()
        captureFullscreenStage("After tapping \(stage) fullscreen", viewport: viewport, app: app)
        return true
    }

    @MainActor
    private func exerciseNativeFullscreen(stage: String, viewport: XCUIElement, app: XCUIApplication) {
        let enter = app.buttons["enterFullscreenButton"]
        XCTAssertTrue(enter.waitForExistence(timeout: 5), "Yarms should offer its own fullscreen action while \(stage)")
        XCTAssertTrue(enter.isHittable, "The fullscreen action should be reachable while \(stage)")
        enter.tap()
        assertExpandedPlayerFits(app, landscape: true)
        captureFullscreenStage("Yarms fullscreen – \(stage)", viewport: viewport, app: app)
        app.buttons["exitFullscreenButton"].tap()
        XCTAssertTrue(enter.waitForExistence(timeout: 5), "Exiting fullscreen should restore the workout while \(stage)")
        captureFullscreenStage("Restored workout – \(stage)", viewport: viewport, app: app)
    }

    @MainActor
    private func captureFullscreenStage(_ stage: String, viewport: XCUIElement, app: XCUIApplication) {
        attachScreenshot("Live TikTok – \(stage)")
        let fullscreen = fullscreenButton(in: viewport)
        let fullscreenStatus = fullscreen.exists
            ? "\(fullscreen.label), enabled: \(fullscreen.isEnabled), hittable: \(fullscreen.isHittable)"
            : "No fullscreen button exposed in the WebKit accessibility tree."
        let tree = String(viewport.debugDescription.prefix(6_000))
        let attachment = XCTAttachment(string: "\(fullscreenStatus)\n\(tree)")
        attachment.name = "Live TikTok accessibility – \(stage)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func isolatedApp(useFixtures: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-YarmsUITestStoreID", UUID().uuidString]
        if useFixtures { app.launchArguments.append("-YarmsUITestFixtures") }
        return app
    }

    @MainActor
    private func exercisePasteConfirmation(reduceMotion: Bool) throws {
        let app = isolatedApp()
        if reduceMotion {
            app.launchArguments.append("-YarmsUITestReduceMotion")
        }
        let videoID = "9\(Int(Date().timeIntervalSince1970 * 1000))"
        let link = "https://www.tiktok.com/@yarms-test/video/\(videoID)"
        UIPasteboard.general.string = link
        app.launch()

        let confirmation = app.staticTexts["librarySaveConfirmation"]
        XCTAssertTrue(app.buttons["emptyPasteLinkButton"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Saved for your next move."].exists,
                       "Opening an empty library should not claim a save")

        app.buttons["emptyPasteLinkButton"].tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 10),
                      "A newly pasted workout should show an inline confirmation")
        XCTAssertEqual(confirmation.label, "Saved for your next move.")
        try assertFeedbackPassesContrastAudit(confirmation, message: "Saved for your next move.", in: app)
        let savedScreenshot = XCTAttachment(screenshot: app.screenshot())
        savedScreenshot.name = reduceMotion ? "Saved workout with Reduce Motion" : "Saved workout confirmation"
        savedScreenshot.lifetime = .keepAlways
        add(savedScreenshot)
        let row = app.descendants(matching: .any).matching(identifier: "workout-\(videoID)")
        XCTAssertTrue(row.firstMatch.waitForExistence(timeout: 10),
                      "The pasted link should create one visible library row")

        UIPasteboard.general.string = link
        let paste = app.buttons["libraryPasteLinkButton"]
        XCTAssertTrue(paste.waitForExistence(timeout: 5))
        paste.tap()
        XCTAssertTrue(app.staticTexts["Already in your library."].waitForExistence(timeout: 5),
                      "Pasting the same video should explain that it is already saved")
        XCTAssertEqual(confirmation.label, "Already in your library.")
        try assertFeedbackPassesContrastAudit(confirmation, message: "Already in your library.", in: app)
        XCTAssertEqual(row.count, 1, "Pasting the same video should not create another row")
        XCTAssertTrue(app.buttons["folder-all"].isSelected,
                      "A duplicate paste should keep All selected so the existing row stays visible")

        UIPasteboard.general.string = "this is not a TikTok link"
        paste.tap()
        let error = app.alerts["Could not update workouts"]
        XCTAssertTrue(error.waitForExistence(timeout: 5),
                      "Invalid clipboard text should show the native paste error")
        XCTAssertFalse(app.staticTexts["Saved for your next move."].exists,
                       "An invalid paste should not retain a save confirmation")
        XCTAssertFalse(app.staticTexts["Already in your library."].exists,
                       "An invalid paste should clear the previous confirmation text")
        error.buttons["OK"].tap()
        XCTAssertFalse(error.exists, "Dismissing the error should return to the library")
        XCTAssertEqual(row.count, 1, "An invalid paste should keep the saved workout")

        app.terminate()
        app.launch()
        XCTAssertTrue(row.firstMatch.waitForExistence(timeout: 10),
                      "The saved workout should survive relaunch")
        XCTAssertFalse(app.staticTexts["Saved for your next move."].exists,
                       "Loading an existing workout must not announce a new save")
        XCTAssertFalse(app.staticTexts["Already in your library."].exists,
                       "A prior duplicate message should not survive relaunch")
    }

    @MainActor
    private func assertFeedbackPassesContrastAudit(_ feedback: XCUIElement, message: String,
                                                   in app: XCUIApplication) throws {
        XCTAssertTrue(feedback.exists && feedback.isHittable,
                      "The save result must be visible before its contrast audit")
        XCTAssertEqual(feedback.label, message)
        let feedbackIdentifier = feedback.identifier
        // Audit this save result only. Existing metadata on the surrounding screen has
        // independent contrast findings; an unknown result without an element must fail.
        try app.performAccessibilityAudit(for: .contrast) { issue in
            guard let element = issue.element else { return false }
            let isFeedback = element.label == message ||
                (!feedbackIdentifier.isEmpty && element.identifier == feedbackIdentifier)
            return !isFeedback
        }
    }

    @MainActor
    private func assertCompletionCopyIsVisible(title: XCUIElement, message: XCUIElement,
                                               above done: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(app.frame.contains(title.frame), "The complete headline should be onscreen")
        XCTAssertTrue(app.frame.contains(message.frame), "The complete supporting message should be onscreen")
        XCTAssertLessThan(title.frame.maxY, done.frame.minY,
                          "The headline should clear the fixed Done action")
        XCTAssertLessThan(message.frame.maxY, done.frame.minY,
                          "The supporting message should clear the fixed Done action")
    }

    @MainActor
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication,
                                    towardTop: Bool = false) {
        // A List row can be absent from the accessibility tree until scrolled into view.
        for _ in 0..<4 {
            if element.exists && element.isHittable { return }
            if towardTop { app.swipeDown() } else { app.swipeUp() }
        }
    }

    @MainActor
    private func tapVisibleLibraryRow(_ row: XCUIElement, in app: XCUIApplication) -> Bool {
        // A large row can be hittable while XCTest's computed tap is beside the
        // home indicator. Tap a safe visible portion; the entire row need not fit.
        var viewport = CGRect.zero
        for _ in 0..<6 {
            let frame = app.frame
            let navigation = app.navigationBars.firstMatch
            var top = navigation.exists ? navigation.frame.maxY + 8 : frame.minY + 8
            var bottom = frame.maxY - 60
            let search = app.searchFields.firstMatch
            if search.exists {
                if search.frame.midY < frame.midY { top = max(top, search.frame.maxY + 8) }
                else { bottom = min(bottom, search.frame.minY - 8) }
            }
            viewport = CGRect(x: frame.minX + 16, y: top,
                              width: frame.width - 32, height: max(0, bottom - top))
            let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            if row.exists {
                let visible = row.frame.intersection(viewport)
                if !visible.isNull && visible.width >= 44 && visible.height >= 44 && row.isHittable {
                    origin.withOffset(CGVector(dx: visible.midX - frame.minX,
                                               dy: visible.midY - frame.minY)).tap()
                    return true
                }
            }
            guard viewport.height >= 44 else { break }
            let towardTop = row.exists && row.frame.midY < viewport.midY
            let startY = viewport.minY + viewport.height * (towardTop ? 0.2 : 0.8)
            let endY = viewport.minY + viewport.height * (towardTop ? 0.8 : 0.2)
            // Keep the scroll gesture away from system controls such as Paste,
            // whose native touch handling also receives drags that start inside it.
            let dragX = min(frame.maxX - 9, frame.midX + 285) - frame.minX
            origin.withOffset(CGVector(dx: dragX, dy: startY - frame.minY))
                .press(forDuration: 0.1,
                       thenDragTo: origin.withOffset(CGVector(dx: dragX, dy: endY - frame.minY)))
        }
        XCTFail("Workout row should expose a safe 44-point tap region; row: \(row.exists ? row.frame : .zero), viewport: \(viewport)")
        return false
    }

    @MainActor
    private func scrollFolderPickerIntoView(_ picker: XCUIElement, in app: XCUIApplication,
                                          towardTop: Bool = false) {
        // iOS 27 can dock search at the bottom. A partly covered picker may
        // report isHittable even when its center is behind the search field.
        for _ in 0..<8 {
            let frame = app.frame
            var scrollTowardTop = towardTop
            if picker.exists {
                let navigation = app.navigationBars.firstMatch
                let top = navigation.exists ? navigation.frame.maxY : frame.minY
                let search = app.searchFields.firstMatch
                let bottom = search.exists && search.frame.minY > frame.midY
                    ? search.frame.minY - 8 : frame.maxY - 8
                let pickerFrame = picker.frame
                if picker.isHittable && pickerFrame.minY >= top && pickerFrame.maxY < bottom { return }
                scrollTowardTop = pickerFrame.minY < top
            }
            // Short drags avoid moving a tall picker from behind Search
            // straight to behind the navigation bar, or back again.
            let x = min(0.975, (frame.width / 2 + 285) / frame.width)
            let top = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.39))
            let bottom = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.55))
            (scrollTowardTop ? top : bottom).press(forDuration: 0.1, thenDragTo: scrollTowardTop ? bottom : top)
        }
        XCTFail("The complete folder picker should scroll clear of navigation and search before tapping")
    }

    @MainActor
    private func scrollFinishAbovePlaybackTray(in app: XCUIApplication) {
        let finish = app.buttons["finishWorkoutButton"]
        let playbackTray = app.buttons["skipBackwardButton"]
        scrollUntilHittable(finish, in: app)
        for _ in 0..<4 {
            if finish.exists && playbackTray.exists &&
               finish.frame.maxY < playbackTray.frame.minY - 8 { return }
            app.swipeUp()
        }
        XCTAssertTrue(finish.exists && playbackTray.exists &&
                      finish.frame.maxY < playbackTray.frame.minY - 8,
                      "Log workout should be fully above the fixed playback tray before tapping")
    }

    @MainActor
    private func pasteUniqueWorkout(into app: XCUIApplication) -> String {
        let videoID = "9\(Int(Date().timeIntervalSince1970 * 1000))"
        pasteWorkout("https://www.tiktok.com/@yarms-test/video/\(videoID)", into: app)
        return videoID
    }

    @MainActor
    private func pasteWorkout(_ link: String, into app: XCUIApplication) {
        UIPasteboard.general.string = link
        app.launch()
        XCTAssertTrue(app.staticTexts["Save a workout"].waitForExistence(timeout: 10),
                      "The library should make its save action clear")
        XCTAssertTrue(app.staticTexts["Folders"].exists,
                      "Folder browsing should have a visible section heading")
        let paste = app.buttons["emptyPasteLinkButton"]
        XCTAssertTrue(paste.waitForExistence(timeout: 10), "An isolated UI test should start with an empty library")
        XCTAssertTrue(paste.isEnabled, "Paste should accept the prepared TikTok link")
        paste.tap()
        XCTAssertTrue(app.buttons["libraryPasteLinkButton"].waitForExistence(timeout: 10),
                      "Pasting should populate the isolated library")
        XCTAssertTrue(app.staticTexts["Saved workouts"].exists,
                      "Saved videos should appear under a distinct library heading")
    }
}
