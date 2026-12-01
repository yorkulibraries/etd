# frozen_string_literal: true

Rails.application.routes.draw do
  # Reports View
  get 'reports/dashboard'
  get 'reports/by_status'
  get 'reports/review_thesis'

  # Student View
  match 'login_as_student/:id' => 'student_view#login_as_student', as: :login_as_student, via: %i[get post]
  match 'logout_as_student' => 'student_view#logout_as_student', as: :logout_as_student, via: %i[get post]
  match 'my' => 'student_view#index', as: :student_view_index, via: %i[get post]
  match 'my/details' => 'student_view#details', as: :student_view_details, via: %i[get post]
  match 'my/thesis/:id/*process_step' => 'student_view#thesis_process_router', as: :student_view_thesis_process,
        via: %i[get post]

  ## LOGIN AND OUT
  get 'logout' => 'sessions#destroy', as: 'logout'
  get 'login' => 'sessions#new', as:  'login'
  get 'invalid_login' => 'sessions#invalid_login', as: 'invalid_login'
  get 'unauthorized' => 'home#unauthorized'

  get 'graduate/email' => 'graduate_email_sessions#new', as: :graduate_email
  get 'graduate/email/enroll' => 'graduate_email_sessions#enroll', as: :graduate_email_enroll
  post 'graduate/email/challenges' => 'graduate_email_sessions#create', as: :graduate_email_challenges
  get 'graduate/email/verify' => 'graduate_email_sessions#show', as: :graduate_email_verify
  post 'graduate/email/verify' => 'graduate_email_sessions#verify'
  post 'graduate/email/resend' => 'graduate_email_sessions#resend', as: :graduate_email_resend
  delete 'students/:student_id/graduate-email-connections/:id' => 'graduate_email_connections#destroy', as: :student_graduate_email_connection
  post 'students/:student_id/graduate-email-invitations/review' => 'graduate_email_invitations#review', as: :review_student_graduate_email_invitations
  post 'students/:student_id/graduate-email-invitations' => 'graduate_email_invitations#create', as: :student_graduate_email_invitations
  delete 'students/:student_id/graduate-email-invitations/:id' => 'graduate_email_invitations#destroy', as: :student_graduate_email_invitation
  get 'graduate/login' => 'graduate_sessions#new', as: :graduate_login
  match 'graduate/enroll' => 'graduate_sessions#enroll', via: %i[get post], as: :graduate_enroll
  get 'graduate/auth/failure' => 'graduate_sessions#failure', as: :graduate_auth_failure
  get 'graduate/auth/:provider/callback' => 'graduate_sessions#callback', as: :graduate_auth_callback
  # Registered OmniAuth strategies handle POST first; all other requests fail closed.
  match 'graduate/auth/:provider' => 'graduate_sessions#unavailable', via: %i[get post], as: :graduate_auth
  get 'my/graduate-connections' => 'graduate_connections#index', as: :graduate_connections
  delete 'my/graduate-connections/:id' => 'graduate_connections#destroy', as: :graduate_connection
  get 'students/:student_id/graduate-connections' => 'graduate_connections#staff_index', as: :staff_student_graduate_connections
  delete 'students/:student_id/graduate-connections/:id' => 'graduate_connections#destroy', as: :student_graduate_connection
  post 'students/:student_id/graduate-invitations' => 'graduate_invitations#create', as: :student_graduate_invitations
  post 'students/:student_id/graduate-sign-in' => 'graduate_sign_in_switches#create', as: :student_graduate_sign_in
  delete 'students/:student_id/graduate-sign-in' => 'graduate_sign_in_switches#destroy'
  get 'students/:student_id/theses/:thesis_id/files/:id/download' => 'document_downloads#show', as: :download_student_thesis_document

  resources :export_logs, path: 'exports'

  resource :settings, only: %i[edit update] do
    get :dspace
    # get :cat_search, on: :member
    # get :email
    # get :item_request
    # get :help
    # get :acquisition_requests
  end

  resources :users do
    get :activity, on: :member
    post :block, on: :member
    post :unblock, on: :member
    get :blocked, on: :collection
  end
  devise_for :users

  resources :gem_records, except: %i[new edit create update destroy]

  resources :students do
    get 'send_invite', on: :member

    resources :theses do
      member do
        post 'organize_student_information'
        post 'update_status'
        post 'accept_licences'
        post 'submit_for_review'
        post 'assign'
        post 'unassign'
        post 'update_notes'
      end


      resource :embargo, only: %i[new create], controller: 'theses/embargo'

      resources :embargo_requests, only: %i[create update], controller: 'theses/embargo_requests' do
        post :select, on: :collection
        post :submit, on: :member
        member do
          post :approve
          post :decline
        end
      end

      resources :replaced_documents, only: [:show], path: 'replaced-files', controller: 'thesis_replaced_documents'

      resources :submission_versions, only: [] do
        resources :submission_documents, only: [:show], path: 'files', controller: 'thesis_submission_documents'
      end

      resources :documents, path: 'files' do
        get 'deleted', on: :collection
      end

      resources :committee_members, only: %i[new create destroy]
    end

    get 'audit_trail', on: :member
    post 'unblock', on: :member
    post 'block', on: :member
    get 'gem_search', on: :collection
  end

  root to: 'home#index'
end
