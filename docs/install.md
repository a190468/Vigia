# Install Vigia

[Português](instalacao.md)

Vigia sits in your Mac's menu bar and tells you when a service on your network stops responding. It requires macOS 13 or later, on Apple Silicon or Intel Macs.

## 1. Download

On the [latest version](https://github.com/a190468/Vigia/releases/latest) page, download the `Vigia-….dmg` file. Use only that page.

## 2. Copy to Applications

1. Open the DMG.
2. Drag **Vigia** to the **Applications** folder in the same window.
3. Eject the Vigia disk in Finder.

The app must be in Applications to update itself.

## 3. Allow the first opening

Vigia is not verified by Apple, because that requires a paid developer account. For that reason, macOS blocks the first opening. The app's code is public, in this repository. If you would rather not allow it, do not install it.

**macOS 15 or later**

1. Open Vigia from the Applications folder. You see the message “Vigia” Not Opened, saying that Apple could not verify it is free of malware. Click **Done**, not Move to Trash.
2. Open **System Settings › Privacy & Security** and scroll to the Security section.
3. Next to “Vigia” was blocked to protect your Mac, click **Open Anyway**. The button is available for about an hour after you try to open the app.
4. Confirm, then enter your Mac password or use Touch ID.

**macOS 13 and 14**

In the Applications folder, Control-click Vigia, choose **Open** and confirm.

You do this once, and it applies only to Vigia. You do not need to turn off any Mac protection. On a Mac managed by a company or school, this option may not appear.

## 4. Find the app

Vigia does not open a window or appear in the Dock. Look for the porthole icon in the menu bar at the top of the screen and click it. If the menu bar is full, the icon may be hidden: quit another menu bar app to make room.

## 5. Add your first service

Click the icon, then **Settings…**. Fill in the name and address, click **Save** and turn on **Monitoring**.

<img src="imagens/ajustes-en.png" width="600" alt="Vigia settings window with a printer being added">

- **IP / Ping:** checks whether a device responds.
- **TCP port:** checks whether a service accepts connections, such as a website on port 443.
- **Bonjour service:** looks for a type of service announced on the network, such as `_ipp._tcp` for printers.

## 6. Allow local network access

On macOS 15 or later, the first check shows the question Allow “Vigia” to find devices on local networks? Click **Allow**. Without it, Vigia cannot check anything on your network.

If the menu shows **No permission**, turn on Vigia in **System Settings › Privacy & Security › Local Network**. Checks resume on their own.

When everything is set, the menu looks like this:

<img src="imagens/menu-en.png" width="340" alt="Vigia menu with two services in green and one with an issue">

## Update

When it opens, Vigia asks GitHub for the latest version. If there is a new one, the menu shows the **Update** button. The app downloads the file, checks it and reopens already updated. Your services are kept.

<img src="imagens/atualizar-en.png" width="340" alt="Vigia menu with the new version notice and the Update button">

- macOS may ask for local network access again after an update.
- If the update fails, click **Download** and repeat steps 1 to 3, replacing the app.

That request to GitHub is the only connection Vigia makes besides the checks you add.

## Check the downloaded file (optional)

Each version comes with a SHA-256 code. In Terminal, compare the result with the one on the version's page:

```sh
shasum -a 256 ~/Downloads/Vigia-*.dmg
```

## Uninstall

Click the icon, then **Quit**, and move Vigia from Applications to the Trash.

## Help

Use **Problem or Suggestion…** in the app's menu or write to app.a190468@gmail.com.
