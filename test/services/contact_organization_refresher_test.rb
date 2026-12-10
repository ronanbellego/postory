require "test_helper"

class ContactOrganizationRefresherTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat")
  end

  test "recalcule l'organisation des contacts nommés « Example » et laisse les autres (#243)" do
    notary = @project.contacts.create!(address: "anne.legall@etude-legall.example.org", organization: "Example")
    seller = @project.contacts.create!(address: "patrick.guillou@example.org", organization: "Example")
    typed = @project.contacts.create!(address: "julien@lilas-immobilier.example.com", organization: "Agence Lilas")

    assert_equal 2, ContactOrganizationRefresher.new.call

    assert_equal "Étude Legall", notary.reload.organization
    assert_nil seller.reload.organization
    assert_equal "Agence Lilas", typed.reload.organization
  end
end
