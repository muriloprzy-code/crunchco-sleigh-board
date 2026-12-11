# Third-party licenses

Sleigh Board is MIT licensed (see [LICENSE](LICENSE)). It redistributes the following third-party files.

## Swagger UI

| | |
| --- | --- |
| Package | `swagger-ui-dist` 5.36.0 (npm registry tarball, sha512 integrity checked) |
| Project | https://github.com/swagger-api/swagger-ui |
| License | Apache License 2.0 |
| Copyright | swagger-ui, Copyright 2020-2021 SmartBear Software Inc. |
| Files | `web/swagger-ui/swagger-ui-bundle.js`, `web/swagger-ui/swagger-ui.css`, `web/swagger-ui/favicon-32x32.png` |
| License files shipped with them | [`web/swagger-ui/LICENSE`](web/swagger-ui/LICENSE), [`web/swagger-ui/NOTICE`](web/swagger-ui/NOTICE), [`web/swagger-ui/swagger-ui-bundle.js.LICENSE.txt`](web/swagger-ui/swagger-ui-bundle.js.LICENSE.txt) (licenses of the libraries bundled inside `swagger-ui-bundle.js`) |

The files are unmodified. They are stored in the IRIS database by the installer and served by
`CrunchCo.REST.DocsBase` at `<web application>/docs`, so the interactive documentation needs no internet access.

## Contest dataset

The InterSystems contest dataset, MIT licensed by InterSystems Corporation, is not part of this repository: the
installer downloads it into `data/contest/` from the official contest setup repository
(see [data/contest/README.md](data/contest/README.md)).
