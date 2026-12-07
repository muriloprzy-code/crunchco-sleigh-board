# Contest dataset

CrunchCo sample data (2026-11-20 to 2027-01-31, reference date 2026-12-11), copied unchanged from the
InterSystems "Holiday Rush" contest setup repository (`dataset/` folder), MIT License,
Copyright (c) 2026 InterSystems Corporation.

The installer (`CrunchCo.Installer`) loads these files into the `SC` namespace with SCO's own loader,
`SC.Core.Util.DataLoader.LoadData`, once. `BOM.csv` is not loaded by that loader and is not used by Sleigh Board.
