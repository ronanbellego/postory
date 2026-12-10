# Gabarit commun des vues d'un projet (maquette V4) : icônes, onglets et menu Projets.
module ProjectsHelper
  # Icônes au trait de la maquette V4 (viewBox 24 × 24). Le contenu est fixe, écrit ici :
  # aucune donnée de l'utilisateur n'y entre.
  PROJECT_ICONS = {
    home: '<path d="M4 11l8-7 8 7"/><path d="M6 9.5V20h12V9.5"/><path d="M10 20v-5h4v5"/>',
    projects: '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/><path d="M3 17.5l9 5 9-5" opacity=".5"/>',
    timeline: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    library: '<path d="M4 5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1z"/>' \
             '<path d="M14 5.5l3.8-1 3.2 14.5-3.8 1z"/>',
    directory: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.6 3.4-5.5 6.5-5.5s5.7 1.9 6.5 5.5"/>' \
               '<path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.7 3 2.4 3.5 5.2"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    pencil: '<path d="M4 20h4L19 9l-4-4L4 16z"/><path d="M13.5 6.5l4 4"/>',
    close: '<path d="M6 6l12 12M18 6L6 18"/>',
    check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    bell: '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20.5a2 2 0 0 0 4 0"/>',
    history: '<path d="M3 12a9 9 0 1 0 3-6.7"/><path d="M3 4v4.5h4.5"/><path d="M12 8v4l3 2"/>',
    sparkle: '<path d="M12 3l1.8 4.7L18.5 9.5l-4.7 1.8L12 16l-1.8-4.7L5.5 9.5l4.7-1.8z"/>' \
             '<path d="M19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8z"/>',
    send: '<path d="M12 19V5M5 12l7-7 7 7"/>',
    mail: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M3.5 7l8.5 6 8.5-6"/>',
    upload: '<path d="M12 20V9M7 14l5-5 5 5"/><path d="M4 5h16"/>',
    note: '<path d="M5 4h14v11l-5 5H5z"/><path d="M14 20v-5h5"/><path d="M8.5 9h7M8.5 12.5h4"/>',
    download: '<path d="M12 4v11M7 10l5 5 5-5"/><path d="M4 19h16"/>',
    trash: '<path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/><path d="M10 11v6M14 11v6"/>',
    calendar: '<rect x="3" y="5" width="18" height="16" rx="3"/><path d="M3 10h18M8 3v4M16 3v4"/>',
    task: '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M8.5 12l2.5 2.5 4.5-5"/>',
    task_open: '<rect x="4" y="4" width="16" height="16" rx="4"/>',
    chevron_left: '<path d="m15 6-6 6 6 6"/>',
    chevron_right: '<path d="m9 6 6 6-6 6"/>',
    external: '<path d="M14 4h6v6"/><path d="M20 4 11 13"/>' \
              '<path d="M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    search: '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',
    chevron_down: '<path d="M6 9l6 6 6-6"/>',
    warning: '<path d="M12 3l10 18H2z"/><path d="M12 10v5M12 18h.01"/>',
    arrow_right: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    database: '<ellipse cx="12" cy="5.5" rx="8" ry="2.8"/><path d="M4 5.5v6c0 1.5 3.6 2.8 8 2.8s8-1.3 8-2.8v-6"/>' \
              '<path d="M4 11.5v6c0 1.5 3.6 2.8 8 2.8s8-1.3 8-2.8v-6"/>',
    label: '<path d="M20.6 13.4l-7.2 7.2a2 2 0 0 1-2.8 0L3 13V3h10l7.6 7.6a2 2 0 0 1 0 2.8z"/>' \
           '<path d="M7.5 7.5h.01"/>',
    refresh: '<path d="M21 12a9 9 0 1 1-2.6-6.4"/><path d="M21 3v6h-6"/>'
  }.freeze

  # Entrées du menu Actions (barre de conversation). Aucune n'est encore branchée en V1.
  # Entrées du bouton « + » qui ne sont pas encore branchées
  PROJECT_ACTIONS = [
    { label: "Rattacher un mail", icon: :mail }
  ].freeze

  PROJECT_KINDS = { "achat_immo" => "Achat immobilier" }.freeze

  RECENT_PROJECTS_LIMIT = 5

  def project_icon(name, size: 18, stroke_width: 1.8, **)
    tag.svg(PROJECT_ICONS.fetch(name).html_safe,
            width: size, height: size, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
            'stroke-width': stroke_width, 'stroke-linecap': "round", 'stroke-linejoin': "round",
            'aria-hidden': true, **)
  end

  # Onglets des vues natives. L'onglet actif se repère au contrôleur, pour rester actif
  # sur toutes les pages d'une vue (une future page « nouvel événement » restera sur la Timeline).
  def project_tabs(project)
    [
      { label: "Timeline", icon: :timeline, path: project_events_path(project), controller: "events" },
      { label: "Bibliothèque", icon: :library, path: project_documents_path(project), controller: "documents" },
      { label: "Annuaire", icon: :directory, path: project_contacts_path(project), controller: "contacts" }
    ].map { |tab| tab.merge(active: controller_name == tab[:controller]) }
  end

  # Vrai quand on arrive dans le projet depuis une autre page (l'accueil, un autre projet, un lien extérieur) ;
  # faux quand on passe d'une de ses vues à une autre (#189)
  def project_entering?(project)
    previous = URI.parse(request.referer.to_s).path.to_s
    prefix = project_path(project)
    previous != prefix && !previous.start_with?("#{prefix}/")
  rescue URI::InvalidURIError
    true
  end

  # Projets du menu Projets : les plus récents, le projet en cours (s'il y en a un) toujours présent.
  def recent_projects(current_project)
    projects = current_user.projects.order(updated_at: :desc).limit(RECENT_PROJECTS_LIMIT).to_a
    return projects if current_project.nil? || projects.include?(current_project)

    [current_project, *projects.first(RECENT_PROJECTS_LIMIT - 1)]
  end

  def project_email_counts(projects)
    ProjectEmail.active.where(project: projects).group(:project_id).count # sans les mails retirés (#19)
  end

  # Teintes des valeurs regroupées, dans l'ordre, communes aux trois vues natives : phases de la Timeline,
  # étiquettes de pièce, organisations de l'Annuaire (components/_view_toolbar.scss, $ps-tones)
  TONES = %w[blue purple green orange pink teal yellow].freeze

  # Classe de la n-ième teinte ; au-delà de la dernière, la suite recommence
  def project_tone(index)
    "ps-tone ps-tone--#{index % TONES.size}"
  end

  # Une teinte par valeur, dans l'ordre donné : { "Financement" => "ps-tone ps-tone--1", … }
  def project_tones(values)
    values.each_with_index.to_h { |value, index| [value, project_tone(index)] }
  end

  # Palette du halo de chaque vue : elle change à chaque changement de vue (components/_project_shell.scss)
  HALO_PALETTES = { "events" => "green", "documents" => "orange", "contacts" => "blue" }.freeze

  # Halo coloré en tête des pages, décoratif. Les autres pages (accueil, Données brutes…) prennent le violet.
  def project_banner
    palette = HALO_PALETTES.fetch(controller_name, "purple")
    tag.div(tag.span(class: "ps-halo-orb"), class: "ps-halo ps-halo--#{palette}", 'aria-hidden': true)
  end

  def project_kind_label(project)
    PROJECT_KINDS.fetch(project.kind) { project.kind&.humanize }
  end

  # Prénom, ou adresse pour un utilisateur qui n'a pas donné son prénom
  def user_display_name(user)
    user.first_name.presence || user.email
  end

  def user_initial(user)
    user_display_name(user).first.upcase
  end
end
