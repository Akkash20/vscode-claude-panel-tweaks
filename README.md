# vscode-claude-panel-tweaks

> **Unofficial.** Not affiliated with or endorsed by Anthropic. These are local edits to the installed Claude Code extension files, not a supported setting. Use at your own risk; every edited file is backed up first.

A PowerShell script and a step-by-step guide that make the Claude Code side panel in VS Code plainer:

| # | Change | File | Survives extension updates |
|---|---|---|---|
| 1 | No text on the side panel tab | VS Code `settings.json` | Yes |
| 2 | No icon on the side panel tab | `package.json` + `resources\blank.svg` | No |
| 3 | Blank title on Claude **editor** tabs (optional) | `extension.js` | No |
| 4 | Grey input box border and send button, no orange | `webview\index.css` | No |
| 5 | No "Claude" in the input placeholder | `webview\index.js` | No |

Tested with Claude Code extension **v2.1.358** on Windows 11. Other versions may use different internal names; the script reports `NOT FOUND` for any step it can't apply.

A printable version of this guide is in [`Claude-Code-panel-tweaks.pdf`](Claude-Code-panel-tweaks.pdf).

---

## Quick start (script)

1. Download [`apply-claude-ui-tweaks.ps1`](apply-claude-ui-tweaks.ps1).
2. Open PowerShell in that folder and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\apply-claude-ui-tweaks.ps1
   ```
3. Each step prints:
   - `DONE`: applied
   - `ALREADY DONE`: already in place
   - `NOT FOUND`: your extension version differs, so do that step by hand (see below)
4. In VS Code, press **Ctrl+Shift+P** and run **Developer: Reload Window**.

The script finds the newest installed Claude Code version and saves each original file as `*.bak` before editing it. You can safely run it more than once.

Options:
```powershell
.\apply-claude-ui-tweaks.ps1 -ExtensionDir "C:\path\to\anthropic.claude-code-x.y.z-win32-x64" -SettingsFile "C:\path\to\settings.json"
```

**After every extension update, run the script again.** An update installs a fresh folder, which undoes steps 2–5.

---

## Manual steps

### 0. Find the extension folder
```
C:\Users\<you>\.vscode\extensions\anthropic.claude-code-<version>-win32-x64\
```
Use the folder with the **highest** version. Every path below is inside it unless noted otherwise.

- Back up each file before editing it, e.g. `extension.js` → `extension.js.bak`.
- The `.js` files are minified into very long lines, so use **Ctrl+F** instead of scrolling.

### 1. Hide the text on the side panel tab (VS Code setting)
1. **Ctrl+Shift+P** → **Preferences: Open User Settings (JSON)**.
2. Add this line inside the `{ }` and save. It applies right away.
   ```json
   "workbench.secondarySideBar.showLabels": false,
   ```

### 2. Hide the icon on the side panel tab
1. Create `resources\blank.svg` with this content:
   ```xml
   <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"></svg>
   ```
2. In `package.json`, search for `"claude-sidebar-secondary"`. You'll see:
   ```json
   "id": "claude-sidebar-secondary",
   "title": "Claude Code",
   "icon": "resources/claude-logo.svg",
   ```
3. In **that block only**, change the icon to `"resources/blank.svg"` and save.

### 3. Blank title on Claude editor tabs (optional)
This only matters if you open Claude in an editor tab instead of the side panel. In `extension.js`:

| Find | Replace with |
|---|---|
| `return"Claude Code";return e.length>25` | `return" ";return e.length>25` |
| `let n=Zp(e.request.title);this.panelTab.title=this.distinctTabTitle?.(n)??n,` | `let n=" ";this.panelTab.title=n,` |

- The short names `n` and `Zp` can differ between versions. To find the second string, search for `this.panelTab.title=this.distinctTabTitle`.
- Side effect: after a restart, a restored editor tab may open the wrong session. Reopen it from the session history.

### 4. Grey input box border and send button
Paste this at the very end of `webview\index.css` (**Ctrl+End**), then save:

```css
/* === custom: neutral input box + send button (no Claude orange) === */
.inputContainer_cKsPxg:not([data-permission-mode=plan]):not([data-permission-mode=bypassPermissions]):focus-within,.inputContainer_UCAeZQ:focus-within{--focus-ring-color:color-mix(in srgb,var(--vscode-foreground,#ccc) 35%,transparent)!important;box-shadow:none!important}
.sendButton_gGYT1w:not([data-permission-mode=plan]):not([data-permission-mode=bypassPermissions]){background-color:var(--vscode-button-secondaryBackground,#3a3d41)!important;color:var(--vscode-button-secondaryForeground,#ccc)!important}
.sendButton_gGYT1w:not([data-permission-mode=plan]):not([data-permission-mode=bypassPermissions]) .sendIcon_gGYT1w,.sendButton_gGYT1w:not([data-permission-mode=plan]):not([data-permission-mode=bypassPermissions]) .stopIcon_gGYT1w{color:var(--vscode-button-secondaryForeground,#ccc)!important}
/* === end custom === */
```

- The panel loads `index.css`. Editing `newLook.css` has no effect unless your panel uses the new look; see Troubleshooting.
- Plan mode and Bypass permissions mode keep their blue and red colors on purpose, as warnings.
- The suffixes such as `cKsPxg` and `gGYT1w` are generated and may change in other versions. If nothing changes, search `index.css` for `--focus-ring-color:var(--app-claude-orange)` and `sendButton_` to find the current names.

### 5. Remove "Claude" from the placeholder
In `webview\index.js`:

| Find (exactly) | Replace with | Count |
|---|---|---|
| `"Ask Claude";if(` | `"Ask anything";if(` | 1 |
| `"Ask Claude to edit\u2026"` | `"Ask to edit\u2026"` | 1 |
| ``to focus or unfocus Claude` `` (ends with a backtick) | ``to focus or unfocus` `` | 2 (Replace All) |

### 6. Reload
**Ctrl+Shift+P** → **Developer: Reload Window**. If something hasn't changed, close VS Code completely and reopen it.

---

## Troubleshooting

If the colors don't change, check which stylesheet the panel actually loads:

1. **Ctrl+Shift+P** → **Developer: Open Webview Developer Tools**, then open **Console**.
2. Switch the **top** dropdown at the top left of the console to **active-frame**.
3. Run:
   ```js
   const c=document.querySelector("[class*=inputContainer_]"), b=document.querySelector("[class*=sendButton_]");
   ({css:[...document.styleSheets].map(s=>s.href).filter(Boolean),
     box:c&&[c.className,getComputedStyle(c).borderColor],
     btn:b&&[b.className,b.dataset.permissionMode,getComputedStyle(b).backgroundColor]})
   ```

If the list shows `newLook.css` instead of `index.css`, put the step 4 rules into `newLook.css` instead, adjusted to the class names the snippet reports.

---

## Undo

- **Step 1:** delete the setting line, or turn *Secondary Side Bar: Show Labels* back on in Settings.
- **Steps 2–5:** copy each `*.bak` file back over its original, or update or reinstall the extension. Then reload VS Code.

---

## Files

| File | What it is |
|---|---|
| `apply-claude-ui-tweaks.ps1` | The script that applies steps 1–5 |
| `Claude-Code-panel-tweaks.pdf` | Printable version of this guide |
| `index.html` | The same guide as a web page, with copy buttons |
| `guide.template.html` | Source for `index.html` and the PDF |
