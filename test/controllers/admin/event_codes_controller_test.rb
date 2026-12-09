require "test_helper"

class Admin::EventCodesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "un utilisateur non admin ne peut pas créer de code événement" do
    sign_in build_user(email: "membre@example.com", username: "Membre")

    assert_no_difference "EventCode.count" do
      post admin_event_codes_path, params: { event_code: { code: "X", text: "X", link: "https://example.com" } }
    end
    assert_redirected_to root_path
  end

  test "un admin ne peut pas enregistrer de lien javascript" do
    sign_in build_user(email: "admin@example.com", username: "Admin", role: "admin")

    assert_no_difference "EventCode.count" do
      post admin_event_codes_path, params: { event_code: { code: "X", text: "X", link: "javascript:alert(1)" } }
    end
    assert_response :unprocessable_entity
  end

  private

  def build_user(email:, username:, role: nil)
    user = User.new(email: email, username: username, age: 30, role: role)
    user.skip_confirmation_notification!
    user.skip_confirmation!
    user.save!
    user
  end
end
