# Contest dataset

CrunchCo sample data (2026-11-20 to 2027-01-31, reference date 2026-12-11) from the InterSystems "Holiday Rush"
contest setup repository, MIT License, Copyright (c) 2026 InterSystems Corporation.

The files are not kept in this repository. The installer (`CrunchCo.Installer.DownloadDataset`) downloads the 17
CSV files into this folder from
[isc-chlangle/sc-developer-contest-setup](https://github.com/isc-chlangle/sc-developer-contest-setup/tree/90f15b90705043aab2cd79092db925acc3604a62/dataset),
pinned to commit `90f15b9`, and checks each one against its SHA-256 (`DATASETFILES`). A file that is already here
and matches is not downloaded again; a download that fails or does not match stops the install with
`INSTALL_DATA_DOWNLOAD_FAILED` or `INSTALL_DATA_HASH_MISMATCH`.

It then loads them into the `SC` namespace with SCO's own loader, `SC.Core.Util.DataLoader.LoadData`, once, and
`BOM.csv` with `SC.Core.Util.DataLoader.LoadBOM` (see the README, F5).
