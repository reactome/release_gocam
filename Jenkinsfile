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
                    // This is a very memory-intensive step, and as such it is necessary to stop unused services to get it to run to completion.
                    // The chatbot's containers (compose project reactome_chatbot) are stopped and later started
                    // again as they are, whichever folder they were started from: never `compose down`/`up`,
                    // which would recreate them from whatever checkout the step happened to cd into.
                    // Oldest first, so Postgres starts before the chats that use it.
                    def chatbotContainers = ''
                    try {
                        sh "sudo service mysql stop"
                        sh "sudo service tomcat stop"
                        chatbotContainers = sh(
                            script: 'docker ps -q --filter label=com.docker.compose.project=reactome_chatbot | tac | tr "\\n" " "',
                            returnStdout: true
                        ).trim()
                        if (chatbotContainers) {
                            sh "docker stop ${chatbotContainers}"
                        }
                        sh "docker run --name $CONT_NAME -v \$(pwd)/${OUTPUT_DIR}:/reactome_gen $ECR_URL:latest"
                        sh "mkdir -p ${downloadPath}/gocam"
                        sh "sudo mv ${OUTPUT_DIR}/reacto-out/*.ttl ${downloadPath}/gocam/"
                        sh "sudo chown -R www-data:reactome ${downloadPath}/gocam/"
                        sh "cd ${downloadPath} && zip -r gocam.zip gocam/"
                        sh "sudo rm -rf ${downloadPath}/gocam"
                    } finally {
                        // Whether or not the generation succeeded: the services come back either way.
                        sh "sudo service mysql start"
                        sh "sudo service tomcat start"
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
