require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "updates the Timeline live when mails are imported in the background (#258)" do
    sign_in @user

    get project_events_path(@project)

    assert_select "turbo-cable-stream-source[signed-stream-name=?]",
                  Turbo::StreamsChannel.signed_stream_name([@project, :mails])
    assert_select "meta[name=turbo-refresh-method][content=morph]"
    assert_select "meta[name=turbo-refresh-scroll][content=preserve]"
  end

  test "redirects to sign in when logged out" do
    get project_events_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the events of the project" do
    @project.events.create!(kind: "event", title: "Signature chez le notaire")
    sign_in @user
    get project_events_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Timeline"
    assert_match "Signature chez le notaire", response.body
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_events_path(@other_project)

    assert_response :not_found
  end

  test "shows mails, events and tasks on one timeline, with a single today marker" do
    travel_to Date.new(2026, 12, 1) do
      email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                   from_name: "Julien Morel", subject: "Votre offre est acceptée",
                                   sent_at: Time.zone.parse("2026-10-02 18:12"))
      ProjectEmail.create!(project: @project, email: email)
      @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: "2026-10-20",
                              phase: "Offre et compromis")
      @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: "2026-12-05", status: "open",
                              phase: "Financement")
      sign_in @user

      get project_events_path(@project)

      assert_equal ["Envoyer le RIB", "Signature du compromis", "Votre offre est acceptée"],
                   css_select(".tl-item .tl-title").map { |title| title.text.strip }
      assert_select ".tl-day", 65, "one line per day, from October 2nd to December 5th"
      assert_select ".tl-day--empty", 62
      assert_select ".tl-today", 1
      assert_select ".tl-day--today[data-date='2026-12-01'] .tl-today", text: /Aujourd'hui · 1 déc\./
      assert_select ".tl-item--task .tl-item-status.visually-hidden", "À faire"
      assert_select ".tl-badge", 0
      assert_select ".tl-item--mail time[datetime='2026-10-02']", "2 oct."
      assert_select ".tl-board[data-view='condensed']"
    end
  end

  test "opens a mail and the source mail of an event in the window frame" do
    email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                 subject: "Votre offre est acceptée", sent_at: 3.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.events.create!(kind: "event", title: "Offre acceptée", starts_on: 2.days.ago, email:)
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-item--mail a.tl-mail-link[href=?][data-turbo-frame='modal']", project_email_path(@project, email)
    assert_select ".tl-detail a[href=?][data-turbo-frame='modal']", project_email_path(@project, email),
                  "Votre offre est acceptée"
  end

  test "offers a Tableau view loading the raw data of the project on demand (#206)" do
    @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open", ends_on: Date.new(2026, 12, 12))
    sign_in @user

    get project_events_path(@project)

    assert_select ".ps-views .ps-view", count: 3
    assert_select ".ps-view[data-view=table][aria-pressed=false]", "Tableau"
    assert_select "[data-timeline-target=tablePane][hidden]" do
      assert_select "turbo-frame#raw_emails[src=?][loading=lazy][refresh=morph]", project_raw_emails_path(@project)
    end
    assert_select "[data-timeline-target=timelinePane] .tl-board"
  end

  test "draws one bar per phase, on the left of the timeline" do
    travel_to Date.new(2026, 12, 1) do
      @project.events.create!(kind: "event", title: "Offre", starts_on: "2026-11-02", phase: "Offre et compromis")
      @project.events.create!(kind: "task", title: "Rétractation", starts_on: "2026-11-03", ends_on: "2026-11-10",
                              phase: "Offre et compromis")
      @project.events.create!(kind: "task", title: "Prêt", starts_on: "2026-11-12", phase: "Financement")
      sign_in @user

      get project_events_path(@project)

      assert_select ".tl-bar", 2
      # 30 jours, du 2 novembre au 1er décembre, le plus récent en haut : le 1er décembre est la rangée 1
      assert_select ".tl-day", 30
      assert_select ".tl-bar[data-phase='Offre et compromis'][style*='grid-row: 22 / 31']", text: "Offre et compromis"
      assert_select ".tl-bar[data-phase='Financement'][style*='grid-row: 20 / 21']"
      assert_select ".tl-item--event .tl-phase.ps-tone--0", "Offre et compromis"
      assert_select ".tl-item--task .tl-phase.ps-tone--1", "Financement"
    end
  end

  test "does not unfold mails, only events and tasks" do
    email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "notaire@etude.example",
                                 subject: "Projet de compromis", sent_at: Time.zone.parse("2026-10-14 10:30"))
    ProjectEmail.create!(project: @project, email: email)
    @project.events.create!(kind: "event", title: "Signature", starts_on: "2026-10-20")
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-item--mail .tl-title", "Projet de compromis"
    assert_select ".tl-item--mail details", 0
    assert_select ".tl-item--event details .tl-detail"
  end

  test "turns the dot of a task into a button to check or reopen it" do
    travel_to Date.new(2026, 12, 1) do
      @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: "2026-11-27", status: "open")
      @project.events.create!(kind: "task", title: "Signer le compromis", ends_on: "2026-10-20", status: "done")
      sign_in @user

      get project_events_path(@project)

      assert_select "form.tl-dot-form", 2
      assert_select "button.tl-dot--check[aria-label='Marquer « Envoyer le RIB » comme faite'][aria-pressed='false']"
      assert_select "button.tl-dot--check[aria-label='Rouvrir « Signer le compromis »'][aria-pressed='true']"
      assert_select ".tl-item--late .tl-title", "Envoyer le RIB"
      assert_select ".tl-item--late .tl-item-status", "En retard, À faire"
      assert_select ".tl-item--done .tl-title", "Signer le compromis"
    end
  end

  test "describes each element for the status filter and the search" do
    email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                 from_name: "Julien Morel", subject: "Votre offre", sent_at: 2.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open")
    @project.events.create!(kind: "task", title: "Signer", status: "done")
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-item[data-status='open'] .tl-title", "Envoyer le RIB"
    assert_select ".tl-item[data-status='done'] .tl-title", "Signer"
    assert_select ".tl-item--mail[data-status='']"
    assert_select ".tl-item--mail[data-search='Votre offre Julien Morel agence@lilas.example']"
    assert_equal ["En cours 1", "Terminées 1"],
                 css_select("button[data-status]").map { |button| button.text.squish }
    assert_select "input#timeline-search[type='search']"
  end

  test "lets the user postpone or delete a task from its details" do
    task = @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: "2026-11-27", status: "open")
    sign_in @user

    get project_events_path(@project)

    assert_select "##{ActionView::RecordIdentifier.dom_id(task, :ends_on)}[value='2026-11-27']"
    assert_select ".tl-task-actions button", "Supprimer"
  end

  test "shows the form to add a task, with the project's contacts and phases" do
    @project.contacts.create!(name: "Claire Dubois", organization: "Étude Dubois", address: "claire@etude.example")
    @other_project.contacts.create!(name: "Paul Martin", address: "paul@example.com")
    @project.events.create!(kind: "event", title: "Offre", phase: "Offre et compromis")
    sign_in @user

    get new_project_event_path(@project)

    assert_response :success
    assert_select "dialog[aria-labelledby='new-task-title'] form[action='#{project_events_path(@project)}']"
    assert_select "input[name='event[waiting]']", 0
    assert_select "input[type='date'][name='event[ends_on]']"
    assert_select "select[name='event[contact_id]'] option", text: "Claire Dubois · Étude Dubois"
    assert_select "select[name='event[contact_id]'] option", text: /Paul Martin/, count: 0
    assert_select "datalist#event-phases option[value='Offre et compromis']"
  end

  test "renders only the frame when the form is loaded in the window" do
    sign_in @user

    get new_project_event_path(@project), headers: { "Turbo-Frame" => "modal" }

    assert_select "turbo-frame#modal dialog"
    assert_select ".ps-topbar", 0
  end

  test "adds a task and refreshes the page" do
    contact = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    sign_in @user

    assert_difference -> { @project.events.count }, 1 do
      post project_events_path(@project), as: :turbo_stream, params: {
        event: { title: "Envoyer le RIB", ends_on: "2026-12-12", contact_id: contact.id, phase: "Acte" }
      }
    end

    task = @project.events.last
    assert_equal ["task", "open", "Envoyer le RIB", Date.new(2026, 12, 12), contact, "Acte"],
                 [task.kind, task.status, task.title, task.ends_on, task.contact, task.phase]
    assert_select "turbo-stream[action='refresh']"
    assert_equal "« Envoyer le RIB » a été ajoutée à la Timeline.", flash[:notice]
  end

  test "keeps the window open with the errors when the title is missing" do
    sign_in @user

    assert_no_difference -> { Event.count } do
      post project_events_path(@project), params: { event: { title: " " } }
    end

    assert_response :unprocessable_content
    assert_select "dialog .tf-errors li", "Intitulé doit être rempli(e)"
  end

  test "refuses a contact of another project" do
    stranger = @other_project.contacts.create!(name: "Paul Martin", address: "paul@example.com")
    sign_in @user

    assert_no_difference -> { Event.count } do
      post project_events_path(@project), params: { event: { title: "Appeler", contact_id: stranger.id } }
    end
    assert_response :unprocessable_content
  end

  test "cannot add a task to another user's project" do
    sign_in @user

    post project_events_path(@other_project), params: { event: { title: "Inventaire" } }

    assert_response :not_found
    assert_equal 0, @other_project.events.count
  end

  test "checks and unchecks a task" do
    task = @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open")
    sign_in @user

    patch project_event_path(@project, task), params: { event: { status: "done" } }

    assert_redirected_to project_events_path(@project)
    assert task.reload.done?

    patch project_event_path(@project, task), params: { event: { status: "open" } }

    assert_not task.reload.done?
  end

  test "postpones a task" do
    task = @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: "2026-11-27", status: "open")
    sign_in @user

    patch project_event_path(@project, task), params: { event: { ends_on: "2026-12-12" } }

    assert_equal Date.new(2026, 12, 12), task.reload.ends_on
  end

  test "notes the manual additions and modifications in the history shown with the element (#230)" do
    @user.update!(first_name: "Pauline")
    sign_in @user
    post project_events_path(@project), params: { event: { kind: "task", title: "Envoyer le RIB", ends_on: "2026-11-27" } }
    task = @project.events.find_by!(title: "Envoyer le RIB")

    patch project_event_path(@project, task), params: { event: { ends_on: "2026-12-12" } }

    assert_equal [%w[created updated], [@user, @user]], [task.event_changes.map(&:action), task.event_changes.map(&:user)]
    get project_event_path(@project, task), headers: { "Turbo-Frame" => "modal" }
    assert_select ".ps-history li", text: /Modifiée par Pauline.*échéance\s+27 nov\.\s+→\s+12 déc\./m
    assert_select ".ps-history del", "27 nov."
    assert_select ".ps-history li", text: /Ajoutée par Pauline/
  end

  test "refuses an unknown status" do
    task = @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open")
    sign_in @user

    patch project_event_path(@project, task), params: { event: { status: "late" } }

    assert_redirected_to project_events_path(@project)
    assert_equal "open", task.reload.status
    assert_match "n'a pas pu être modifiée", flash[:alert]
  end

  test "offers to edit an event or a task in its details, like a row of the Annuaire" do
    event = @project.events.create!(kind: "event", title: "Signature", starts_on: "2026-12-20", phase: "Signature")
    task = @project.events.create!(kind: "task", title: "RIB de la banque", status: "open")
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-detail[data-controller=inline-edit]", 2
    assert_select "button[data-action='inline-edit#edit']", text: /Modifier/, count: 2
    assert_select "form.tl-edit-form[action=?]", project_event_path(@project, event) do
      assert_select "input[name='event[title]'][value=Signature]"
      assert_select "input[name='event[starts_on]'][value='2026-12-20']"
      assert_select "input[name='event[phase]'][value=Signature][list=timeline-phases]"
      assert_select "select[name='event[contact_id]'] option", text: "Claire Dubois"
    end
    assert_select "form.tl-edit-form[action=?]", project_event_path(@project, task) do
      assert_select "input[name='event[title]'][value=?]", "RIB de la banque"
      assert_select "input[name='event[ends_on]']"
      assert_select "input[name='event[starts_on]']", 0
    end
    assert_select "datalist#timeline-phases option[value=Signature]"
  end

  test "edits the title, the dates, the contact and the phase" do
    contact = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    task = @project.events.create!(kind: "task", title: "RIB", status: "open")
    sign_in @user

    patch project_event_path(@project, task),
          params: { event: { title: "RIB de la banque", starts_on: "2026-12-01", ends_on: "2026-12-10",
                             contact_id: contact.id, phase: "Financement" } }

    assert_redirected_to project_events_path(@project)
    assert_equal "« RIB de la banque » a été modifiée.", flash[:notice]
    task.reload
    assert_equal ["RIB de la banque", Date.new(2026, 12, 1), Date.new(2026, 12, 10), contact, "Financement"],
                 [task.title, task.starts_on, task.ends_on, task.contact, task.phase]
  end

  test "keeps the element unchanged when the title is emptied or the contact belongs to another project" do
    event = @project.events.create!(kind: "event", title: "Signature")
    stranger = @other_project.contacts.create!(name: "Paul Martin", address: "paul@example.com")
    sign_in @user

    patch project_event_path(@project, event), params: { event: { title: " " } }
    assert_match "« Signature » n'a pas pu être modifiée", flash[:alert]

    patch project_event_path(@project, event), params: { event: { title: "Signature", contact_id: stranger.id } }
    assert_nil event.reload.contact_id
  end

  test "deletes a task" do
    task = @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open")
    sign_in @user

    assert_difference -> { @project.events.count }, -1 do
      delete project_event_path(@project, task)
    end
    assert_redirected_to project_events_path(@project)
  end

  test "cannot change or delete a task of another user's project" do
    task = @other_project.events.create!(kind: "task", title: "Inventaire", status: "open")
    sign_in @user

    patch project_event_path(@other_project, task), params: { event: { status: "done" } }
    assert_response :not_found

    sign_in @user
    delete project_event_path(@other_project, task)
    assert_response :not_found
    assert_equal "open", task.reload.status
  end

  test "lists undated elements apart" do
    @project.events.create!(kind: "task", title: "Choisir le déménageur")
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-undated .tl-title", "Choisir le déménageur"
    assert_select ".tl-board", 0
  end

  test "explains when the timeline is empty" do
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-empty"
    assert_select ".tl-today", 0
    assert_select ".tl-board", 0
  end

  test "shows a task in a window, its source mail opening in the same window" do
    contact = @project.contacts.create!(name: "Claire Dubois", organization: "Étude Dubois")
    email = @user.emails.create!(message_id: "<rib@example.com>", from_address: "claire@etude.example", subject: "RIB")
    task = @project.events.create!(kind: "task", title: "Recevoir le RIB du vendeur", status: "open", contact: contact,
                                   email: email, starts_on: Date.new(2026, 11, 2), ends_on: Date.new(2026, 11, 20))
    sign_in @user

    get project_event_path(@project, task), headers: { "Turbo-Frame" => "modal" }

    assert_response :success
    assert_select "turbo-frame#modal dialog.ps-side .ps-side-sheet h2", "Recevoir le RIB du vendeur"
    assert_select ".mail-facts", text: /Tâche.*À faire.*Du.*2 novembre 2026.*Échéance.*20 novembre 2026.*Claire Dubois, Étude Dubois/m
    assert_select ".mail-facts a[href=?]:not([data-turbo-frame])", project_email_path(@project, email), "RIB"
    assert_select "a[data-turbo-frame='_top'][href=?]", project_events_path(@project, anchor: "timeline-task-#{task.id}"),
                  "Voir dans la Timeline"
  end

  test "returns 404 for an event of another project" do
    event = @other_project.events.create!(kind: "event", title: "Ouverture du testament")
    sign_in @user

    get project_event_path(@project, event)

    assert_response :not_found
  end
end
