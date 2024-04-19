ApiRouteSet::V1.draw(self) do
  scope module: 'em' do
    scope(controller: :user_notifications) do
      get 'user_notifications', action: :index, as: 'user_notifications'
      post 'user_notifications', action: :create
      put 'user_notifications/:id', action: :update
      delete 'user_notifications/:id/read', action: :read
      delete 'user_notifications/:id', action: :destroy
    end

    scope(controller: :metadatum) do
      get 'metadata', action: :index, as: 'metadata'
      post 'metadata', action: :create
      put 'metadata', action: :update
      delete 'metadata', action: :destroy
    end

    scope(controller: :upload_proxy) do
       post "/uploads/proxy", to: "upload_proxy#create"
    end
  end

  scope(controller: :info) do
    get 'diagnose', action: :diagnose, as: 'api_diagnose'
  end
end

get "diagnose" => "info#diagnose"

resources :courses do
  member do
    get 'live_session', action: :live_session, as: "course_live_session"
  end
end

scope module: 'em' do
  scope(controller: :modules) do
    get 'courses/:course_id/em_modules', action: 'index', as: 'em_course_modules'
    get 'courses/:course_id/em_modules/:id', action: 'show', as: 'em_course_module'
  end

  scope(controller: :users) do
    get '/users/:user_id/programs', action: 'programs', as: 'em_user_programs'
    get 'courses/:course_id/account', action: 'account', as: 'em_user_account'
    get 'courses/:course_id/policies', action: 'policies', as: 'em_user_policies'
    get 'users/:user_id/policies', action: 'policies', as: 'em_user_account_policies'
  end
end
# resources :modules, as: "em_course_modules"
