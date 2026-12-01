# frozen_string_literal: true

# Administrators and managers turn graduate sign-in on or off for one student.
class GraduateSignInSwitchesController < ApplicationController
  protect_from_forgery with: :exception
  before_action :load_staff_student

  def create
    unless params[:identity_verified] == '1'
      return redirect_to destination, alert: 'Confirm that you verified this student’s identity before turning on graduate sign-in.'
    end
    unless GraduateAuthentication.active_student?(@student)
      return redirect_to destination, alert: 'Graduate sign-in cannot be turned on for a blocked student.'
    end

    GraduateSignInSwitch.enable!(student: @student, actor: current_user)
    redirect_to destination, notice: 'Graduate sign-in is on. The graduate can now sign in with Google or an emailed code using an email address on their record.'
  rescue GraduateAuthentication::Rejected, ActiveRecord::ActiveRecordError
    redirect_to destination, alert: 'Graduate sign-in could not be turned on. Try again.'
  end

  def destroy
    unless params[:confirmation] == '1'
      return redirect_to destination, alert: 'Confirm that you want to turn off graduate sign-in.'
    end

    GraduateSignInSwitch.disable!(student: @student, actor: current_user)
    redirect_to destination, notice: 'Graduate sign-in is off. Connected accounts, pending invitations and graduate sessions were removed.'
  rescue GraduateAuthentication::Rejected, ActiveRecord::ActiveRecordError
    redirect_to destination, alert: 'Graduate sign-in could not be turned off. Try again.'
  end

  private

  def load_staff_student
    raise CanCan::AccessDenied unless GraduateAuthentication.staff_authorized?(current_user) && session[:return_to_user_id].blank?

    @student = Student.find(params[:student_id])
    authorize! :manage_graduate_authentication, @student
    response.set_header('Cache-Control', 'no-store')
  end

  def destination
    staff_student_graduate_connections_path(@student)
  end
end
