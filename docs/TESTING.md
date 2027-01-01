# Core Test Cases

## 1.1 Create a new document using the main menu
- Preconditions: the app is running.
- Steps: `File -> New...`
- Expected result: 
	* A new document window opens with an empty list. 
	* Window title - "Untitled" 

## 1.2 Create a new document using a shortcut
- Preconditions: the app is running.
- Steps: `Cmd + N`
- Expected result: 
	* A new document window opens with an empty list. 
	* Window title - "Untitled"

===

## 2.1 Open an existing document using the main menu
- Preconditions: the app is running.
- Steps: `File -> Open...` -> Select an existing document file with the `.nlist` extension.
- Expected result: The selected document window opens.

## 2.2 Open an existing document using a shortcut
- Preconditions: the app is running.
- Steps: `Cmd + O` -> Select an existing document file with the `.nlist` extension.
- Expected result: The selected document window opens.

===

## 3.1 Close a saved document using the main menu
- Preconditions:
	* A document is open.
	* The document is saved.
- Steps: `File -> Close`
- Expected result: The document window is closed.

## 3.2 Close a saved document using a shortcut
- Preconditions:
	* A document is open.
	* The document is saved.
- Steps: `Cmd + W`
- Expected result: The document window is closed.

## 3.3 Close an unsaved document using a shortcut
- Preconditions:
	* A new document is open.
	* The document has unsaved changes.
- Steps: `Cmd + W`
- Expected result: The save confirmation dialog is shown.

## Promotional screenshots (macOS)

In Xcode, select the `macOS` scheme and the `PromoScreenshots` test plan, then run tests. This plan runs `PromoScreenshotTests` in English (US). The regular `macOS` plan excludes this suite.

Prepare the capture environment before running the plan:

- In System Settings → Appearance, turn off **Tint window background with wallpaper color**.
- Keep the Mac unlocked and available for UI testing. Allow Screen Recording for the UI test runner if requested.
- Use one display scale and the same system accessibility display settings when generating a set of captures. Keep the area behind the document visually consistent during a run.

To verify backdrop independence, repeat the same scenario with contrasting light and dark wallpapers, keeping the display, window geometry, and other appearance settings identical. Compare the title bar and picker materials in the resulting PNGs.

A controlled comparison on macOS 27.3.1 with temporary white and black windows directly behind the promotional document produced byte-identical 1384 × 1384 PNGs for `Plan-light` and `IconPicker-dark`, including their captures against the existing desktop. The capture workflow uses the standard native window mode without an additional backing window. Keep wallpaper tinting disabled to prevent wallpaper-derived system color differences.

The tests select and restore the light or dark appearance and open disposable copies of the bundled plan documents. Each document window measures 580 × 580 points. In Xcode's Report navigator, open the test result and the corresponding test's attachments to view or export `Plan-light`, `Plan-dark`, `ColorPicker-dark`, `IconPicker-dark`, and `Focus-dark` as native PNGs with transparent surroundings and shadows.
