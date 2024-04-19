# bin/sh

sh ./create_shared_folders.sh
# echo '---> Running bundle install'
# docker-compose --env-file canvas-lms/deploy/.deploy.env.staging -f docker-compose.run.yml run --rm web bundle install
echo '---> Running database migration'
docker-compose --env-file .deploy.env.staging -f docker-compose.run.yml run --rm web bundle exec rake db:migrate RAILS_ENV=production
echo '---> Running assets compilation'
docker-compose --env-file .deploy.env.staging -f docker-compose.run.yml run --rm web bundle exec rake canvas:compile_assets RAILS_ENV=production
echo '---> Removing existing image'
docker-compose --env-file .deploy.env.staging -f docker-compose.run.yml down --remove-orphans
echo '---> Starting Application'
docker-compose --env-file .deploy.env.staging -f docker-compose.run.yml up -d
echo '---> Done! Application Started'
echo '---> Removing dangling images from server'
docker image prune -f
