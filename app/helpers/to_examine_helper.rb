# Ce qui attend une décision sous les mails de la Timeline (#249) : on distingue les suggestions de l'agent des
# éléments à valider, que l'outil range à l'import sans que l'agent ait lu le mail.
module ToExamineHelper
  # Ce qui attend une décision (#249) : les suggestions de l'agent et les éléments à valider (pièces jointes
  # rangées par l'outil à l'import, #172), seulement ce qui existe.
  # « 2 suggestions de l'agent », « 3 éléments à valider », « 2 suggestions de l'agent · 1 élément à valider »
  def to_examine_parts(suggestions, reviews)
    [(pluralize(suggestions, "suggestion de l'agent", plural: "suggestions de l'agent") if suggestions.positive?),
     (pluralize(reviews, "élément à valider", plural: "éléments à valider") if reviews.positive?)].compact
  end
end
