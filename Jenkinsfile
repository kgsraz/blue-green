pipeline {
  agent any

  options {
    disableConcurrentBuilds()                 // два релиза не переключают окружения разом
    timeout(time: 10, unit: 'MINUTES')
  }
  triggers { pollSCM('* * * * *') }           // раз в минуту проверяем Git
  parameters {
    booleanParam(name: 'BREAK_APP', defaultValue: false,
                 description: 'Имитировать неисправный релиз')
  }
  environment {
    IMAGE     = "bg-app:${env.BUILD_NUMBER}"
    HOST_PORT = '8090'                        // порт Nginx, не должен совпадать с портом Jenkins
  }

  stages {
    stage('Test')         { steps { sh 'docker build --target test app' } }
    stage('Build')        { steps { sh 'docker build -t "$IMAGE" app' } }
    stage('Deploy')       { steps { sh 'bash scripts/bg.sh deploy "$IMAGE"' } }
    stage('Health check') { steps { sh 'bash scripts/bg.sh check' } }
    stage('Switch')       { steps { sh 'bash scripts/bg.sh switch' } }
  }

  post {
    success { echo "Релиз ${env.BUILD_NUMBER} опубликован" }
    failure { echo 'Релиз не выпущен, подробности в логе упавшей стадии' }
  }
}
