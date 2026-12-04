# Boîte Gmail reliée à Postory (#7). « new » explique ce que Postory lira, puis le bouton part vers Google
# (POST /auth/google_oauth2, géré par OmniAuth). Google revient sur « create », qui enregistre la boîte ;
# un refus ou une erreur ramène sur « new » avec un message (route auth/failure).
class MailAccountsController < ApplicationController
  include HomeLoading

  layout :home_layout

  # Motifs d'échec renvoyés par OmniAuth, traduits ; tout autre motif prend le message générique
  FAILURES = {
    "access_denied" => "Vous avez refusé l'accès à Gmail : aucune boîte n'a été reliée."
  }.freeze
  FAILURE = "La connexion à Gmail n'a pas abouti. Réessayez dans un instant.".freeze

  def new
    load_home unless turbo_frame_request?
    @failure = FAILURES.fetch(params[:message], FAILURE) if params[:message].present?
  end

  def create
    account = GmailAccountLinker.new(current_user, request.env["omniauth.auth"]).call
    redirect_to root_path, notice: "Votre boîte Gmail #{account.address} est reliée."
  rescue GmailAccountLinker::MissingScope
    redirect_to new_mail_account_path, alert: "Postory n'a pas reçu le droit de lire vos mails : " \
                                              "cochez-le sur l'écran de Google pour relier votre boîte."
  end
end
