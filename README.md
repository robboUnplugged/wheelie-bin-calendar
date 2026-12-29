# Wheelie Bin Calendar

Automatically generates an iCal (.ics) calendar for bin collections using North Yorkshire Council data.

The calendar can be automatically updated and published daily using GitHub Actions and GitHub Pages.

---

## Features

- Automatic retrieval of bin collection dates
- Daily updates to capture bank holiday and seasonal changes
- Compatible with iCalendar subscriptions
- Reminder definitions for 6pm the day before collection
- Consistent event identifiers to support calendar synchronisation
- Automatic duplicate detection
- Change detection to prevent unnecessary Git commits
- Protection against failed requests and empty council responses
- Automatic deployment to GitHub Pages
- No additional access tokens or paid services required

---

## Quick Start

### 1. Fork or download this repository

Click **Fork** on GitHub or clone locally:

```bash
git clone https://github.com/robboUnplugged/wheelie-bin-calendar.git
```

PowerShell 7 or later is recommended when running the script locally.

---

### 2. Get your bin collection URL

1. Open your council bin calendar page
2. Press **F12** (Developer Tools)
3. Go to the **Network** tab
4. Refresh the page
5. Look for a request containing:

```
/ajax?_wrapper_format=drupal_ajax
```

6. Copy the full URL

> **Important:** This URL may contain address-specific information. Do not commit it to source control or share it publicly.

---

### 3. Set your URL

```powershell
$env:BIN_URL = "your-url-here"
```

---

### 4. Run the script

```powershell
.\Get-WheelieBinCalendar.ps1
```

This will generate the following file in the script directory:

```
bins.ics
```

If the collection dates have not changed, the existing calendar file will be retained.

---

### 5. (Optional) Automate with GitHub

1. Fork this repository
2. Go to **Settings → Secrets and variables → Actions**
3. Select **New repository secret**
4. Add the following secret:
   - Name: `BIN_URL`
   - Value: your bin collection URL
5. Go to **Settings → Pages**
6. Under **Build and deployment**, set the source to **GitHub Actions**
7. Open the **Actions** tab
8. Enable workflows if prompted
9. Select **Update Wheelie Bin Calendar**
10. Select **Run workflow** and choose the `main` branch

No additional GitHub Pages workflow is required.

Once both workflow jobs have completed successfully, your calendar will be available at:

```
https://YOURUSERNAME.github.io/wheelie-bin-calendar/bins.ics
```

If you renamed the repository, adjust the URL accordingly.

#### Automatic updates

The workflow is scheduled to run daily at **04:15 UTC**.

It can also be triggered manually from the **Actions** tab at any time.

The workflow:

- Retrieves the latest collection dates
- Validates the returned data
- Regenerates the calendar when required
- Commits changes only when collection data has changed
- Publishes the calendar directly to GitHub Pages

If retrieval or parsing fails, the existing published calendar is retained.

---

### 6. Add to Google Calendar

1. Open Google Calendar in a web browser
2. Locate **Other calendars**
3. Click **+ → From URL**
4. Paste your published `.ics` URL
5. Select **Add calendar**

Your bin calendar will now update automatically.

> Subscribe using the calendar URL rather than downloading and importing the file. Imported calendars do not automatically receive updates.

Google Calendar controls how frequently external calendars are refreshed. Changes may take 24 hours or longer to appear.

Some calendar applications may ignore embedded reminders. Configure notifications within your calendar application if required.

---

## How it works

1. Retrieves bin collection data from the North Yorkshire Council website
2. Parses and validates upcoming collection dates using UK date formatting
3. Removes past dates and duplicate collections
4. Generates an iCalendar file with consistent event identifiers
5. Compares the generated calendar against the existing file
6. Saves and commits the calendar only when changes are detected
7. Deploys the calendar directly to GitHub Pages
8. Subscribed calendar applications retrieve the updated calendar

---

## Error Handling

The script is designed to protect the existing calendar if:

- The `BIN_URL` environment variable is missing
- The council website is unavailable
- The council returns an empty response
- Collection dates cannot be parsed
- No upcoming collections are found

Workflow failures can be reviewed in the GitHub Actions tab.

---

## Privacy

The bin collection URL is stored as a GitHub Actions repository secret.

The generated calendar contains collection dates and collection types, but does not intentionally include the source URL or property address.

Please note that the generated calendar and its collection dates are publicly accessible when published using public GitHub Pages.

---

## Limitations

- Currently designed for North Yorkshire Council
- Changes to the council website may require updates to the parsing logic
- The calendar only contains collection dates provided by the council
- Calendar subscription refresh intervals are controlled by the calendar provider
- Reminder support varies between calendar applications
- Scheduled GitHub Actions workflows may be delayed or disabled following extended repository inactivity

---

## Author

Created by **robboUnplugged** on 17 March 2026.
