docker exec -it simple-gitlab-cicd-gitlab-runner-1 gitlab-runner register ^
  --non-interactive ^
  --url "http://192.168.31.61:8939" ^
  --registration-token "2j5ByDhn7syYbTzhL9yF" ^
  --executor "docker" ^
  --docker-image "docker:29.1.3-cli" ^
  --description "docker-runner" ^
  --tag-list "test,prod,dev" ^
  --docker-volumes "/var/run/docker.sock:/var/run/docker.sock" ^
  --docker-pull-policy "if-not-present"