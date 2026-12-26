# frozen_string_literal: true

module Scarpe::Components::Calzini
  def arc_element(props, &block)
    dc = props["draw_context"] || {}
    rotate = dc["rotate"]
    HTML.render do |h|
      h.div(id: html_id, style: arc_style(props)) do
        h.svg(width: props["width"], height: props["height"]) do
          h.path(d: arc_path(props), transform: "rotate(#{rotate}, #{props["width"] / 2}, #{props["height"] / 2})")
        end
        block.call(h) if block_given?
      end
    end
  end

  def rect_element(props)
    dc = props["draw_context"] || {}
    rotate = dc["rotate"]
    raw_fill = props["fill"] || dc["fill"]
    pattern_id = "rect-pattern-#{html_id}"

    HTML.render do |h|
      h.div(id: html_id, style: drawable_style(props)) do
        svg_width = props["width"].to_i
        svg_height = props["height"].to_i
        if props["curve"]
          svg_width += 2 * props["curve"].to_i
          svg_height += 2 * props["curve"].to_i
        end
        h.svg(width: svg_width, height: svg_height) do
          # The wrapper already applies left/top; the SVG uses local coordinates.
          if image_pattern_fill?(raw_fill)
            h.defs do
              h.pattern(id: pattern_id, patternUnits: "userSpaceOnUse", width: svg_width, height: svg_height) do
                h.image(href: raw_fill, width: svg_width, height: svg_height, preserveAspectRatio: "xMidYMid slice")
              end
            end
            attrs = { x: 0, y: 0, width: props["width"], height: props["height"], style: rect_svg_style_with_pattern(props, pattern_id) }
          else
            attrs = { x: 0, y: 0, width: props["width"], height: props["height"], style: rect_svg_style(props) }
          end
          attrs[:rx] = props["curve"] if props["curve"]

          h.rect(**attrs, transform: "rotate(#{rotate} #{svg_width / 2} #{svg_height / 2})")
        end
      end
    end
  end

  def line_element(props)
    HTML.render do |h|
      h.div(id: html_id, style: line_div_style(props)) do
        h.svg(width: props["x2"], height: props["y2"]) do
          h.line(x1: props["left"], y1: props["top"], x2: props["x2"], y2: props["y2"], style: line_svg_style(props))
        end
      end
    end
  end

  def star_element(props, &block)
    dc = props["draw_context"] || {}
    raw_fill = props["fill"] || dc["fill"] || "black"
    stroke = first_color_of(props["stroke"], dc["stroke"], "black")
    outer = props["outer"]
    pattern_id = "star-pattern-#{html_id}"
    transform = build_svg_transform(dc, outer / 2, outer / 2)

    HTML.render do |h|
      h.div(id: html_id, style: star_style(props)) do
        h.svg(width: outer, height: outer) do
          if image_pattern_fill?(raw_fill)
            # Create SVG pattern for image fill
            h.defs do
              h.pattern(id: pattern_id, patternUnits: "userSpaceOnUse", width: outer, height: outer) do
                h.image(href: raw_fill, width: outer, height: outer, preserveAspectRatio: "xMidYMid slice")
              end
            end
            polygon_attrs = { points: star_points(props), style: "fill:url(##{pattern_id});stroke:#{stroke};stroke-width:2" }
            polygon_attrs[:transform] = transform if transform
            h.polygon(**polygon_attrs)
          else
            fill = first_color_of(raw_fill, "black")
            polygon_attrs = { points: star_points(props), style: "fill:#{fill};stroke:#{stroke};stroke-width:2" }
            polygon_attrs[:transform] = transform if transform
            h.polygon(**polygon_attrs)
          end
        end
        block.call(h) if block_given?
      end
    end
  end

  def oval_element(props, &block)
    dc = props["draw_context"] || {}
    raw_fill = props["fill"] || dc["fill"] || "black"
    stroke = first_color_of(props["stroke"], dc["stroke"], "black")
    strokewidth = props["strokewidth"] || dc["strokewidth"] || "2"
    radius = props["radius"]
    svg_width = radius * 2
    svg_height = props["height"] || radius * 2 # If there's a height, it's an oval, if not, circle
    center = props["center"] || false
    pattern_id = "oval-pattern-#{html_id}"

    HTML.render do |h|
      h.div(id: html_id, style: oval_style(props)) do
        h.svg(width: svg_width, height: svg_height) do
          if image_pattern_fill?(raw_fill)
            h.defs do
              h.pattern(id: pattern_id, patternUnits: "userSpaceOnUse", width: svg_width, height: svg_height) do
                h.image(href: raw_fill, width: svg_width, height: svg_height, preserveAspectRatio: "xMidYMid slice")
              end
            end
            h.ellipse(
              cx: center ? radius : 0,
              cy: center ? svg_height / 2 : 0,
              rx: svg_width ? svg_width / 2 : radius,
              ry: svg_height ? svg_height / 2 : radius,
              style: "fill:url(##{pattern_id});stroke:#{stroke};stroke-width:#{strokewidth};",
            )
          else
            fill = first_color_of(raw_fill, "black")
            h.ellipse(
              cx: center ? radius : 0,
              cy: center ? svg_height / 2 : 0,
              rx: svg_width ? svg_width / 2 : radius,
              ry: svg_height ? svg_height / 2 : radius,
              style: "fill:#{fill};stroke:#{stroke};stroke-width:#{strokewidth};",
            )
          end
        end
        block.call(h) if block_given?
      end
    end
  end

  private

  # Detect if a fill value is an image path (for pattern fills)
  # Shoes3 supports fill("image.png") to fill shapes with an image pattern
  IMAGE_EXTENSIONS = %w[.png .jpg .jpeg .gif .svg .webp .bmp].freeze

  def image_pattern_fill?(fill)
    return false unless fill.is_a?(String)
    return false if fill.start_with?("#") # hex color
    return false if fill.start_with?("rgb") # rgb/rgba
    # Check if it looks like an image file path
    IMAGE_EXTENSIONS.any? { |ext| fill.downcase.end_with?(ext) }
  end

  def arc_style(props)
    drawable_style(props).merge({
      left: "#{props["left"]}px",
      top: "#{props["top"]}px",
      width: "#{props["width"]}px",
      height: "#{props["height"]}px",
    })
  end

  def arc_path(props)
    center_x = props["width"] / 2
    center_y = props["height"] / 2
    radius_x = props["width"] / 2
    radius_y = props["height"] / 2
    start_angle_degrees = radians_to_degrees(props["angle1"]) % 360
    end_angle_degrees = radians_to_degrees(props["angle2"]) % 360
    large_arc_flag = (end_angle_degrees - start_angle_degrees) % 360 > 180 ? 1 : 0

    "M#{center_x} #{center_y} L#{props["width"]} #{center_y} " \
      "A#{radius_x} #{radius_y} 0 #{large_arc_flag} 0 " \
      "#{center_x + radius_x * Math.cos(degrees_to_radians(end_angle_degrees))} " \
      "#{center_y + radius_y * Math.sin(degrees_to_radians(end_angle_degrees))} Z"
  end

  def line_div_style(props)
    drawable_style(props).merge({
      left: "#{props["left"]}px",
      top: "#{props["top"]}px",
    })
  end

  def line_svg_style(props)
    {

      "stroke": first_color_of(props["stroke"], (props["draw_context"] || {})["stroke"], "black"),
      "stroke-width": "4",
    }.compact
  end

  def rect_svg_style(props)
    {
      stroke: first_color_of(props["stroke"], (props["draw_context"] || {})["stroke"]),
      #"stroke-width": "1",
      fill: first_color_of(props["fill"], (props["draw_context"] || {})["fill"]),
    }.compact
  end

  def rect_svg_style_with_pattern(props, pattern_id)
    {
      stroke: first_color_of(props["stroke"], (props["draw_context"] || {})["stroke"]),
      fill: "url(##{pattern_id})",
    }.compact
  end

  def star_style(props)
    drawable_style(props).merge({
      width: dimensions_length(props["width"]),
      height: dimensions_length(props["height"]),
    }).compact
  end

  def oval_style(props)
    drawable_style(props).merge({
      width: dimensions_length(props["width"]),
      height: dimensions_length(props["height"]),
    })
  end

  def star_points(props)
    angle = 2 * Math::PI / props["points"]
    coordinates = []

    props["points"].times do |i|
      outer_angle = i * angle
      inner_angle = outer_angle + angle / 2

      coordinates.concat(star_get_coordinates(outer_angle, inner_angle, props))
    end

    coordinates.join(",")
  end

  def star_get_coordinates(outer_angle, inner_angle, props)
    outer_x = props["outer"] / 2 + Math.cos(outer_angle) * props["outer"] / 2
    outer_y = props["outer"] / 2 + Math.sin(outer_angle) * props["outer"] / 2

    inner_x = props["outer"] / 2 + Math.cos(inner_angle) * props["inner"] / 2
    inner_y = props["outer"] / 2 + Math.sin(inner_angle) * props["inner"] / 2

    [outer_x, outer_y, inner_x, inner_y]
  end

  def arrow_element(props)
    left = props["left"]
    top = props["top"]
    width = props["width"]
    end_x = left + width
    end_y = top
    stroke_width = width / 2
    dc = props["draw_context"] || {}
    fill = first_color_of(props["fill"], dc["fill"], "black")
    stroke = first_color_of(props["stroke"], dc["stroke"], "black")
    rotate = dc["rotate"]

    stroke_width = width / 4

    HTML.render do |h|
      h.div(id: html_id, style: arrow_div_style(props)) do
        h.svg do
          h.defs do
            h.marker(
              id: "head",
              viewBox: "0 0 70 70",
              markerWidth: stroke_width.to_s,
              markerHeight: stroke_width.to_s,
              refX: "5",
              refY: "5",
              orient: "auto-start-reverse",
            ) do
              h.path(d: "M 0 0 L 10 5 L 0 10 z", fill: fill)
            end
          end

          h.line(
            x2: left.to_s,
            y2: top.to_s,
            x1: end_x.to_s,
            y1: end_y.to_s,
            fill: fill,
            stroke: stroke,
            "stroke-width" => stroke_width.to_s,
            "marker-end" => "url(#head)",
            transform: "rotate(#{rotate}, #{left + width / 2}, #{top})",
          )
        end
      end
    end
  end
  def arrow_div_style(props)
    drawable_style(props).merge({
      position: "absolute",
      left: "#{props["left"]}px",
      top: "#{props["top"]}px",
    })
  end
end
