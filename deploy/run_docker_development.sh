# bin/sh

sh ./create_shared_folders.sh
# `rake db:reset_encryption_key_hash`
# echo '---> Running bundle install'
# docker-compose --env-file deploy/.deploy.env.development -f deploy/docker-compose.local2.yml run --rm web bundle install
# docker-compose --env-file .deploy.env.development -f docker-compose.local2.yml build
# Initial setup
# docker-compose --env-file .deploy.env.development -f docker-compose.local2.yml run --rm web bundle exec rake db:create db:initial_setup
echo '---> Running database migration'
docker-compose --env-file .deploy.env.development -f docker-compose.local2.yml run --rm web bundle exec rake db:migrate RAILS_ENV=production
echo '---> Running assets compilation'
docker-compose --env-file .deploy.env.development -f docker-compose.local2.yml run --rm web bundle exec rake canvas:compile_assets RAILS_ENV=production
echo '---> Removing existing image'
docker-compose --env-file .deploy.env.development -f docker-compose.local2.yml down --remove-orphans
echo '---> Starting Application'
docker-compose --env-file .deploy.env.development -f docker-compose.local2.yml up -d
echo '---> Done! Application Started'
echo '---> Removing dangling images from server'
docker image prune -f
