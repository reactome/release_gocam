// This Jenkinsfile is used by Jenkins to run the 'DataExport' step of Reactome's release.
// It requires that the 'DiagramConverter' step has been run successfully before it can be run.

import org.reactome.release.jenkins.utilities.Utilities

// Shared library maintained at 'release-jenkins-utils' repository.
def utils = new Utilities()

pipeline{
    agent any

    environment {
        ECR_URL = 'public.ecr.aws/reactome/release-gocam'
        CONT_NAME = 'gocam_container'
        CONT_ROOT = '/opt/release-go-cam-generator'
        OUTPUT_DIR = "gocam_output"
        // The top-level pathways whose GO-CAM models curators have approved for
        // publication, space separated. Every model is published in gocam/ and
        // gocam.zip; gocam-metabolism.zip, which the website links, holds only
        // the models under these. The website keeps the same list (its Pathway
        // Browser's download tab, gocam.ts): change both together.
        APPROVED_TOP_LEVEL_PATHWAYS = 'R-HSA-1430728' // Metabolism
    }

    stages{
        stage('Check Download Directory succeeded'){
            steps{
                script{
                    utils.checkUpstreamBuildsSucceeded("File-Generation/job/DownloadDirectory/")
                }
            }
        }

        stage('Setup: Pull and clean docker environment'){
            steps{
                sh "docker pull ${ECR_URL}:latest"
                sh """
                     if docker ps -a --format '{{.Names}}' | grep -Eq '${CONT_NAME}'; then
                         docker rm -f ${CONT_NAME}
                     fi
                   """
            }
        }

        stage('Main: Run GOCAM Generation'){
            steps{
                script{
                    def releaseVersion = utils.getReleaseVersion()
                    def downloadPath = "${env.ABS_DOWNLOAD_PATH}/${releaseVersion}"

                    sh "mkdir -p ${OUTPUT_DIR}"
                    sh "sudo rm ${OUTPUT_DIR}/* -rf"
                    sh "cp ${downloadPath}/biopax.zip ${OUTPUT_DIR}"
                    // This is a very memory-intensive step, and as such it is necessary to stop the chatbot to get it to run to completion.
                    // The chatbot's containers (compose project reactome_chatbot) are stopped and later started
                    // again as they are, whichever folder they were started from: never `compose down`/`up`,
                    // which would recreate them from whatever checkout the step happened to cd into.
                    // Oldest first, so Postgres starts before the chats that use it.
                    def chatbotContainers = ''
                    try {
                        chatbotContainers = sh(
                            script: 'docker ps -q --filter label=com.docker.compose.project=reactome_chatbot | tac | tr "\\n" " "',
                            returnStdout: true
                        ).trim()
                        if (chatbotContainers) {
                            sh "docker stop ${chatbotContainers}"
                        }
                        sh "docker run --name $CONT_NAME -v \$(pwd)/${OUTPUT_DIR}:/reactome_gen $ECR_URL:latest"
                        // Run again for the same release, everything here is made afresh:
                        // nothing left from the last run, and no archive appended to.
                        sh "sudo rm -rf ${downloadPath}/gocam ${downloadPath}/gocam.zip ${downloadPath}/gocam-metabolism.zip"
                        sh "mkdir -p ${downloadPath}/gocam"
                        sh "sudo mv ${OUTPUT_DIR}/reacto-out/*.ttl ${downloadPath}/gocam/"
                        sh "sudo chown -R www-data:reactome ${downloadPath}/gocam/"
                        // The folder stays: the website links each pathway's model in it.
                        sh "cd ${downloadPath} && zip -r gocam.zip gocam/"
                        sh "./approved-models.sh ${downloadPath} ${APPROVED_TOP_LEVEL_PATHWAYS} > ${OUTPUT_DIR}/approved-models.txt"
                        sh "test -s ${OUTPUT_DIR}/approved-models.txt"
                        sh "cd ${downloadPath} && zip gocam-metabolism.zip -@ < ${env.WORKSPACE}/${OUTPUT_DIR}/approved-models.txt"
                    } finally {
                        // Whether or not the generation succeeded: the chatbot comes back either way.
                        if (chatbotContainers) {
                            sh "docker start ${chatbotContainers}"
                        }
                    }
                }
            }
        }

        // Archive everything on S3, and move the 'diagram' folder to the download/vXX folder.
        stage('Post: Archive Outputs'){
            steps{
                script{
                    def releaseVersion = utils.getReleaseVersion()
                    def dataFiles = ["${OUTPUT_DIR}/reacto-out/*"]
                    def logFiles = ["${OUTPUT_DIR}/reports/*"]
                    def foldersToDelete = []
                    
                    sh "sudo chown -R jenkins:jenkins ${OUTPUT_DIR}/reacto-out/"
                    sh "sudo chown -R jenkins:jenkins ${OUTPUT_DIR}/reports/"
                    
                    utils.cleanUpAndArchiveBuildFiles("go_cams", dataFiles, logFiles, foldersToDelete)
                }
            }
        }
    }
}
