class EventCode < ApplicationRecord
  has_many :posts

  # Le lien et la couleur sont affichés sur la page publique des futurs.
  validates :link, format: { with: %r{\Ahttps?://[^\s"'<>]+\z}i, message: "doit commencer par http:// ou https://" }, allow_blank: true
  validates :color, format: { with: /\A(#\h{3,8}|[a-z]+|(rgb|rgba|hsl|hsla)\([\d\s.,%]+\))\z/i, message: "n'est pas une couleur valide" }, allow_blank: true
end
