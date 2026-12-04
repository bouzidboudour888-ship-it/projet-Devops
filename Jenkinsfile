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
                changeRequest target: 'dev'
            }

            stages {
                stage('Checkout') {
                    steps {
                        deleteDir()
                        checkout scm
                    }
                }

                stage('Setup') {
                    steps {
                        bat 'docker version'
                    }
                }

                stage('Build') {
                    parallel {
                        stage('Build Node.js 22') {
                            steps {
                                powershell '''
                                    docker build --build-arg NODE_VERSION=22 -t "$($env:IMAGE_NAME)-node22" . *> build-node22.log
                                    $exitCode = $LASTEXITCODE
                                    Get-Content build-node22.log
                                    exit $exitCode
                                '''
                            }
                        }

                        stage('Build Node.js 24') {
                            steps {
                                powershell '''
                                    docker build --build-arg NODE_VERSION=24 -t "$env:IMAGE_NAME" . *> build-node24.log
                                    $exitCode = $LASTEXITCODE
                                    Get-Content build-node24.log
                                    exit $exitCode
                                '''
                            }
                        }
                    }
                }

                stage('Run (Docker)') {
                    steps {
                        bat 'docker run -d --name %CONTAINER_NAME% -p 127.0.0.1::3000 %IMAGE_NAME%'
                    }
                }

                stage('Smoke Test') {
                    steps {
                        catchError(
                            buildResult: 'FAILURE',
                            stageResult: 'FAILURE',
                            catchInterruptions: false
                        ) {
                            powershell '''
                                $binding = docker port $env:CONTAINER_NAME 3000/tcp
                                if ($LASTEXITCODE -ne 0 -or -not $binding) {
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

                        archiveArtifacts artifacts: 'build-node22.log,build-node24.log,smoke-result.txt,pipeline-report.txt'
                    }
                }
            }

            post {
                unsuccessful {
                    archiveArtifacts artifacts: 'build-node22.log,build-node24.log,smoke-result.txt',
                                     allowEmptyArchive: true
                }

                cleanup {
                    bat returnStatus: true, script: 'docker rm -f %CONTAINER_NAME%'
                }
            }
        }
    }
}