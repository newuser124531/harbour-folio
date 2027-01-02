# Jolla Harbour QA notes

## Notes for the reviewer

Newuser Folio 1.0.6 is an ARM64 Sailfish app. It opens as **Folio** in the app
grid. The editor runs on the device and works in flight mode. No account or
separate office service is needed. Open the library’s pull-down menu and
choose **Example documents** for sample files. These open read-only. Use
**Save a copy** to get an editable file, or start from **Create document**.

The RPM contains the Euro-Office engine and helper libraries in private
directories below `/usr/share/harbour-folio/`. The Sailjail and D-Bus identity
is `newuser124531.harbour-folio`. For a test upgrade from an earlier release,
use the [one-time profile copy](Installation.md#copy-your-previous-folio-profile).
Sources and third-party notices are in the matching source archive
and in the app under **About → Licence and credits**.

| Sailjail access | Purpose |
| --- | --- |
| Documents, Downloads, RemovableMedia | Open and save files in user-selected locations. |
| Pictures | Read a local picture when the user chooses **Insert picture**. |
| Camera | Insert a photo when the user chooses **Take a photo**. |
| Internet | Download or update a spelling dictionary on request. Files come from a pinned Euro-Office revision over HTTPS. Proofing runs locally with the downloaded files. |
| Sharing via the base profile | Use the native share sheet for documents, exported files and print hand-off. **Print** prepares a PDF for an installed print target. |

[Privacy notice](Privacy.md) · [Compatibility](Compatibility.md) · [Dependency sources and notices](../UPSTREAM.md)

## Device checklist

Install the stable `harbour-folio-1.0.6-1.aarch64.rpm` through Harpoon.
Device testing confirmed that 1.0.6 opens without restarting the home screen
and that the app cover works. Record the device model, Sailfish OS version,
release tag and RPM SHA-256 for the full checklist. Use copies of files you
can safely edit. Open from the app grid and File Browser so the tests
exercise the regular Sailjail launch paths.

| Check | Expected result |
| --- | --- |
| Clean install and upgrade | Launch Folio from the app grid immediately after installing or upgrading, without restarting the home screen. One Folio launcher is present and About shows 1.0.6. If you copied the previous profile, check settings and recent files, then restore a test draft and save a copy. |
| App cover | Minimise Folio from the library and check that the icon is centred and both actions are visible. Open a document and minimise again. Check that the icon and actions appear over the still. Return, scroll or edit, then minimise to check that the still updates. Test the folder and plus actions, cancel a picker, and check that opening a new file still prompts about unsaved edits. Close the document and check that the still clears. |
| Native file access and sharing | Open local files from Documents and Downloads, including a cold **Open with** from File Browser. Open a second file while Folio is running and check that it reaches the existing window. Try removable media if available. Share a saved copy and verify it opens in the destination. |
| Offline Word editing | In flight mode, create, edit, save and reopen DOCX and ODT. Type with the native keyboard, apply formatting and paste with and without formatting. Check the saved text and layout. |
| Offline workbook editing | In XLSX and ODS, enter a formula by tapping a reference cell. Drag the round handle to select a range, copy it and paste values. Check **Tools → Fill by dragging**, then Undo. Save, reopen and verify the formula and cell values. |
| Offline presentation editing | Open or create PPTX and ODP. Edit text, reorder slides, save and reopen. Export a PDF and verify page order. |
| PDF output | Annotate an unprotected PDF, fill a form and change reading modes. Merge two sample PDFs and extract a page. Check the saved output in another reader. Redact sample text and confirm the exported PDF neither displays it nor yields it to search or text extraction. |
| Source files | Edit and reopen a Markdown file and a Python file. Check Markdown preview and save a source edit in flight mode. |
| Pictures and drawing placement | In a word document, workbook, presentation and unprotected PDF, tap **Insert picture** and confirm the file chooser opens. Select a JPEG from Downloads and confirm the picture appears. Cancel a second pick and confirm it leaves the document unchanged. Repeat from command search. Choose a line or shape from the nested menu and check that Folio returns directly to the editor. Place a line by its ends and a shape by its opposite corners. Try on a later page, slide or sheet. Cancel a placement with Back. Save and reopen each file. |
| Photo insertion and printing | Insert a photo with **Take a photo**, close and reopen the saved file. Use **Print** to check the generated PDF and native share sheet. If a print target is installed, verify the hand-off. |
| Downloadable proofing | In **Settings → Spelling dictionaries**, download English (UK) and a second language. In a Word document set each proofing language in turn, check a misspelling and apply a suggestion. Repeat offline. Update and remove a dictionary and verify the installed list. |

Record each result as pass, fail or untested. Include steps and a small sample
file for regressions. Log collection and the wider test matrix are in
[Device testing](Device-testing.md).

## Before submission

1. Review `out/harbour/harbour-validation.log`, including any warnings.
2. Confirm the RPM and matching source archive checksums against
   `out/harbour/harbour-validated.sha256` and the release's `SHA256SUMS`.
3. Attach the tested RPM to the Harbour submission and use the versioned
   source link, listing text and screenshots in the [Store listing](Harbour-listing.md).
   Supply the confirmed device and Sailfish OS details with these QA notes.
