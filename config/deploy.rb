require 'mina/rails'
require 'mina/git'
# require 'mina/rbenv'  # for rbenv support. (https://rbenv.org)
# require 'mina/rvm'    # for rvm support. (https://rvm.io)

# Basic settings:
#   domain       - The hostname to SSH to.
#   deploy_to    - Path to deploy into.
#   repository   - Git repo to clone from. (needed by mina/git)
#   branch       - Branch name to deploy. (needed by mina/git)


set :application_name, 'Canvas LMS'
# Set to your fork (open-source default placeholder).
repository = 'git@github.com:YOUR_ORG/canvas-lms.git'
branch = ENV['branch'] || 'master'
deploy_dir = '/home/bitnami/em-lms'
app_dir = deploy_dir + '/canvas-lms'
assets_dir = deploy_dir + '/assets'
domain = ENV['ip'].to_s.empty? ? "34.133.21.31" : ENV['ip']
user = 'bitnami'

set :deploy_to, deploy_dir
set :repository, repository

if ENV['on'] == 'production'
  set :domain, 'foobar.com'
  env_file = './deploy/.deploy.env.prod'
else
  set :domain, domain
  env_file = './deploy/.deploy.env.staging'
end

#set :identity_file, '~/path/to/pem/file'
set :user, user  # Username in the server to SSH to.
set :forward_agent, true     # SSH forward_agent.

task :setup_remote do
  comment 'Setting Up Remote...'
  [deploy_dir, assets_dir, "#{assets_dir}/dist", "#{assets_dir}/node_modules"].each do |dir|
    comment "Creating #{dir}"
    command "mkdir -p #{dir}"
  end
  invoke :clone
end

task :clone => [:set_deploy_dir] do
  comment 'Git Cloning Remote Repo...'
  command %{git clone #{repository}}
end

task :set_deploy_dir do
  comment 'Setting deploy_dir to... ' + deploy_dir
  command %{cd #{deploy_dir}}
  command %{echo 'Current Directory....' && pwd}
end

task :set_app_dir do
  comment 'Setting app_dir to... ' + app_dir
  command %{cd #{app_dir}}
  command %{echo 'Current Directory....' && pwd}
end

task :check_env_file => [:set_app_dir] do
  comment 'Checking env_file ' + env_file
  command %{ls #{env_file} || exit }
end

task :copy_env_file do
  comment 'Copying env_file ' + env_file
  run(:local) {
    command %{scp #{env_file} #{user}@#{domain}:#{app_dir}/deploy/#{env_file.split('/').last}}
  }
end

task :download_env_file do
  comment 'Copying env_file ./deploy/.deploy.env.gcp'
  run(:local) {
    command %{scp #{user}@#{domain}:#{app_dir}/deploy/.deploy.env.gcp .deploy.env.gcp-server-backup}
  }
end

task :pull => [:set_app_dir] do
  comment "Checking out #{branch}..."
  command %{git fetch origin #{branch} && git checkout #{branch} && git pull origin #{branch}}
end

task :initialize => [:set_app_dir] do
  comment 'Initializing Remote Repo...'
  command %{sh ./deploy/deploy_init.sh}
end

task :build_containers => [:set_app_dir] do
  comment 'Building containers...'
  command %{docker-compose --env-file #{env_file} build}
end

task :remove_containers => [:set_app_dir] do
  comment 'Removing containers...'
  command %{docker-compose --env-file #{env_file} down}
end

task :bundle => [:set_app_dir] do
  comment 'Running Bundle install...'
  command %{rm -f Gemfile.rails61.lock}
  command %{touch Gemfile.rails61.lock}
  command %{chmod a+rw Gemfile.rails61.lock}
  command %{docker-compose --env-file #{env_file} run --rm web bundle install}
end

task :migration => [:set_app_dir] do
  comment 'Running Database migrations...'
  command %{docker-compose --env-file #{env_file} run --rm web bundle exec rake db:migrate RAILS_ENV=production}
end

task :compile_assets => [:set_app_dir] do
  comment 'Running assets compilation...'
  command %{docker-compose --env-file #{env_file} run --rm web bundle exec rake canvas:compile_assets RAILS_ENV=production}
end

task :compile_brandable_assets => [:set_app_dir] do
  comment 'Running brandable assets compilation...'
  command %{docker-compose --env-file #{env_file} run --rm web bundle exec rake brand_configs:generate_and_upload_all RAILS_ENV=production}
end

task :start_containers => [:set_app_dir] do
  comment 'Starting containers...'
  command %{docker-compose --env-file #{env_file} up -d}
end

task :stop_containers => [:set_app_dir] do
  comment 'Building containers...'
  command %{docker-compose --env-file #{env_file} stop}
end

desc "Deploys the current version to the server"
task :deploy_app do
  invoke :check_env_file
  invoke :pull
  invoke :initialize
  invoke :bundle
  invoke :migration
  if ["true", true].include?(ENV['compile_assets'])
    invoke :compile_assets
  end
  invoke :build_containers
  invoke :start_containers
end
