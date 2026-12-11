// Open a source folder next to the saved dashboard.
(folder as text) as table =>
    Folder.Contents(
        let
            Location = try Excel.CurrentWorkbook(){[Name = "DashboardWorkbookLocation"]}[Content]{0}[Column1] otherwise null,
            // Excel reports the location as C:\folder\[dashboard.xlsx]Sheet.
            WorkbookFolder = if Location is text then Text.BeforeDelimiter(Location, "[", {0, RelativePosition.FromEnd}) else ""
        in
            if Text.EndsWith(WorkbookFolder, "\") then
                if folder = "" then WorkbookFolder else WorkbookFolder & "data\" & folder
            else error "Save and open the dashboard from a local Windows folder that contains the data folder."
    )
