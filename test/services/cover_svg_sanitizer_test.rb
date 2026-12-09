require "test_helper"

class CoverSvgSanitizerTest < ActiveSupport::TestCase
  GENERATED = <<~SVG.freeze
    <svg class="cover-svg" shape-rendering="auto" viewBox="0 0 250 350" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg"><defs><radialGradient id="gradient1-1" cx="50%" cy="50%" r="50%"><stop offset="0%" style="stop-color: rgb(151, 255, 77); stop-opacity: 1;"/></radialGradient></defs><rect x="0" y="0" width="100%" height="100%" fill="hsl(95, 50%, 13%)" class="cover-bg-rect"/><g data-cover-editor-target="curveGroup" transform="translate(125, 175) scale(0.5, 0.5) translate(-125, -175)"><path d="M 0,87.5 C 12.72,42.00 19.44,79.52 0,0" fill="url(#gradient1-1)" stroke="none"/></g></svg>
  SVG

  test "garde une couverture produite par le générateur" do
    result = Nokogiri::HTML5.fragment(CoverSvgSanitizer.call(GENERATED))

    assert_equal "0 0 250 350", result.at_css("svg")["viewBox"]
    assert_equal "url(#gradient1-1)", result.at_css("path")["fill"]
    assert_equal "curveGroup", result.at_css("g")["data-cover-editor-target"]
    assert_includes result.at_css("stop")["style"], "stop-color: rgb(151, 255, 77)"
  end

  test "retire scripts, gestionnaires d'événements et contenus étrangers" do
    evil = <<~SVG
      <svg onload="alert(1)"><script>alert(2)</script><foreignObject><img src=x onerror=alert(3)></foreignObject>
      <a href="javascript:alert(4)"><rect/></a><use href="#x"/><g data-action="click->x#y">
      <path d="M0 0" fill="url(javascript:alert(5))" style="stop-color: expression(alert(6)); fill: url(http://evil)"/></g></svg>
      <img src=x onerror=alert(7)>
    SVG
    result = CoverSvgSanitizer.call(evil)

    %w[onload script foreignObject onerror <a <use data-action javascript expression evil <img].each do |fragment|
      refute_includes result, fragment
    end
  end

  test "renvoie nil sans svg exploitable" do
    assert_nil CoverSvgSanitizer.call(nil)
    assert_nil CoverSvgSanitizer.call("<p>texte</p>")
  end
end
