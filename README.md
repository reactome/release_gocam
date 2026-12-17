# reactome_go-cams_pipline
This pipeline generates go-cam ttl files from Biopax and validates them

The pipeline Biopax3 file was added to the root of this repo before running the pipeline. 

To build the environment container:

```bash
docker build -t reactome-pathway2go:latest .
```

and to run the pipeline run:

```bash
docker run -v $(pwd)/reactome_gen:/reactome_gen reactome-pathway2go:latest
```

This will create TTL GO-CAM files reactome_gen/reacto-out and reports in reactome_gen/reports 

## Published models

The release step publishes every model in the release's `gocam/` folder and in
`gocam.zip`, and the models curators have approved for publication in
`gocam-metabolism.zip`: those of the pathways under the top-level pathways in
the Jenkinsfile's `APPROVED_TOP_LEVEL_PATHWAYS` (Metabolism, for now).
`approved-models.sh` lists them from the release's
`ReactomePathwaysRelation.txt`; `test/approved-models.test.sh` checks it.
