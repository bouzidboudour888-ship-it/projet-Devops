pipeline {
    agent { label 'windows' }

    options {
        skipDefaultCheckout()
    }

    environment {
        IMAGE_NAME = "projet-devops-pr:${BUILD_NUMBER}-${CHANGE_ID}"
        CONTAINER_NAME = "projet-devops-pr-${CHANGE_ID}-${BUILD_NUMBER}"
    }

    stages {
        stage('Build & Smoke sur PR') {
            when {
                beforeAgent true
                changeRequest target: 'dev'
            }

            stages {
                stage('Checkout') {
                    steps {
                        checkout scm
                    }
                }

                stage('Setup') {
                    steps {
                        bat 'docker version'
                    }
                }

                stage('Build') {
                    steps {
                        powershell '''
                            docker build -t $env:IMAGE_NAME . *> build.log
                            $exitCode = $LASTEXITCODE
                            Get-Content build.log
                            exit $exitCode
                        '''
                    }
                }

                stage('Run (Docker)') {
                    steps {
                        bat 'docker run -d --name %CONTAINER_NAME% -p 127.0.0.1::3000 %IMAGE_NAME%'
                    }
                }

                stage('Smoke Test') {
                    steps {
                        catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                            powershell '''
                                $binding = docker port $env:CONTAINER_NAME 3000/tcp
                                if ($LASTEXITCODE -ne 0) {
                                    'FAILED - port Docker introuvable' | Set-Content smoke-result.txt
                                    exit 1
                                }

                                $url = "http://$binding/health"
                                for ($attempt = 1; $attempt -le 10; $attempt++) {
                                    try {
                                        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3
                                        $body = $response.Content | ConvertFrom-Json
                                        if ($response.StatusCode -eq 200 -and $body.status -eq 'ok') {
                                            'PASSED - HTTP 200, status=ok' | Set-Content smoke-result.txt
                                            exit 0
                                        }
                                    } catch {
                                        Write-Host "Tentative $attempt : $($_.Exception.Message)"
                                    }
                                    Start-Sleep -Seconds 1
                                }

                                'FAILED - reponse /health inattendue' | Set-Content smoke-result.txt
                                exit 1
                            '''
                        }
                    }
                }

                stage('Archive Artifacts') {
                    steps {
                        writeFile file: 'pipeline-report.txt',
                                  text: "PR #${env.CHANGE_ID} vers ${env.CHANGE_TARGET}\nBuild #${env.BUILD_NUMBER}: ${currentBuild.currentResult}\n"
                        archiveArtifacts artifacts: 'build.log,smoke-result.txt,pipeline-report.txt'
                    }
                }
            }

            post {
                always {
                    archiveArtifacts artifacts: 'build.log,smoke-result.txt', allowEmptyArchive: true
                    bat(returnStatus: true, script: 'docker rm -f %CONTAINER_NAME%')
                }
            }
        }
    }
}