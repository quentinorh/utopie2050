# Filtre le SVG de couverture envoyé par le navigateur avant de l'enregistrer
# ou de l'afficher sans échappement. Le générateur ne produit qu'un petit
# ensemble de balises : tout le reste (script, foreignObject, use, liens,
# attributs on*, URL externes…) est supprimé.
class CoverSvgSanitizer
  ALLOWED_TAGS = %w[
    svg g defs radialgradient lineargradient stop rect path circle ellipse line polygon polyline
  ].freeze

  ALLOWED_ATTRIBUTES = %w[
    class id transform d x y width height cx cy r rx ry fx fy x1 y1 x2 y2 points offset
    fill stroke stroke-width stroke-linecap stroke-linejoin stroke-opacity fill-opacity opacity
    viewbox preserveaspectratio shape-rendering xmlns gradientunits gradienttransform style
  ].freeze

  # Cibles Stimulus posées par l'éditeur (ex. data-cover-editor-target).
  DATA_TARGET_ATTRIBUTE = /\Adata-[a-z0-9-]+-target\z/
  ALLOWED_STYLE_PROPERTIES = %w[stop-color stop-opacity fill stroke opacity fill-opacity stroke-opacity].freeze
  SAFE_VALUE = /\A[\w\s#().,%+\-\/]*\z/
  LOCAL_URL = /\Aurl\(\s*#[\w-]+\s*\)\z/
  # Seules fonctions acceptées dans une valeur (couleurs et transformations).
  ALLOWED_FUNCTIONS = %w[rgb rgba hsl hsla translate scale rotate matrix skewx skewy].freeze
  MAX_LENGTH = 500_000

  def self.call(markup)
    new(markup).call
  end

  def initialize(markup)
    @markup = markup.to_s
  end

  # Renvoie le SVG nettoyé, ou nil s'il ne reste aucun <svg> exploitable.
  def call
    return nil if @markup.blank? || @markup.bytesize > MAX_LENGTH

    fragment = Nokogiri::HTML5.fragment(@markup)
    svg = fragment.at_css("svg")
    return nil unless svg

    clean_element(svg)
    svg.to_html
  rescue ArgumentError, Nokogiri::SyntaxError
    nil
  end

  private

  def clean_element(element)
    element.attribute_nodes.each do |attribute|
      attribute.remove unless allowed_attribute?(attribute)
    end

    element.children.each do |child|
      if child.element? && ALLOWED_TAGS.include?(child.name.downcase)
        clean_element(child)
      elsif child.text? && child.content.strip.empty?
        next
      else
        child.remove
      end
    end
  end

  def allowed_attribute?(attribute)
    name = attribute.name.downcase
    value = attribute.value.to_s
    return false if attribute.namespace.present? && name != "xmlns"

    if name.match?(DATA_TARGET_ATTRIBUTE)
      value.match?(/\A[\w\s-]*\z/)
    elsif name == "style"
      attribute.value = clean_style(value)
      attribute.value.present?
    elsif name == "id" || name == "class"
      value.match?(/\A[\w\s-]*\z/)
    elsif name == "xmlns"
      value == "http://www.w3.org/2000/svg"
    elsif %w[fill stroke].include?(name)
      safe_paint?(value)
    else
      ALLOWED_ATTRIBUTES.include?(name) && safe_value?(value)
    end
  end

  def safe_value?(value)
    return false unless value.match?(SAFE_VALUE)

    value.scan(/([a-z_-]+)\s*\(/i).flatten.all? { |function| ALLOWED_FUNCTIONS.include?(function.downcase) }
  end

  def safe_paint?(value)
    value.strip.match?(LOCAL_URL) || safe_value?(value)
  end

  def clean_style(style)
    style.split(";").filter_map do |declaration|
      property, value = declaration.split(":", 2).map { |part| part.to_s.strip }
      next unless ALLOWED_STYLE_PROPERTIES.include?(property.to_s.downcase)
      next unless value.present? && safe_paint?(value)

      "#{property.downcase}: #{value}"
    end.join("; ")
  end
end
