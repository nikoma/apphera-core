# HTTP Range-header pagination, compatible with the `clean_pagination` gem the
# API was built on (MIT licensed; the gem itself no longer supports Rails >= 5).
#
#   paginate total_count, max_per_page do |limit, offset|
#     render json: scope.limit(limit).offset(offset)
#   end
#
# Clients send `Range-Unit: items` and `Range: items=0-24`; responses carry
# `Content-Range`, `Accept-Ranges`, `Link` (next/prev/first/last) and use 206
# for partial content.
module CleanPagination
  extend ActiveSupport::Concern

  def paginate(total_items, max_range_size, options = {})
    options[:allow_render] = true if options[:allow_render].nil?
    options[:raise_errors] ||= false

    headers["Accept-Ranges"] = "items"
    headers["Range-Unit"] = "items"

    requested_from = 0
    requested_to = [0, total_items - 1].max

    if request.headers["Range-Unit"] == "items" && request.headers["Range"].present? &&
       request.headers["Range"] =~ /(\d+)-(\d*)/
      requested_from = ::Regexp.last_match(1).to_i
      requested_to = ::Regexp.last_match(2).present? ? ::Regexp.last_match(2).to_i : Float::INFINITY
    end

    if requested_from > requested_to || (requested_from.positive? && requested_from >= total_items)
      headers["Content-Range"] = "*/#{total_items}"
      raise RangeError, "invalid pagination range" if options[:raise_errors]

      render plain: "invalid pagination range", status: :range_not_satisfiable if options[:allow_render]
      return
    end

    available_to = [requested_to, total_items - 1, requested_from + max_range_size - 1].min
    available_limit = available_to - requested_from + 1

    headers["Content-Range"] =
      available_limit.zero? ? "*/0" : "#{requested_from}-#{available_to}/#{total_items}"

    yield available_limit, requested_from
    response.status = 206 if available_limit < total_items && response.status == 200

    requested_limit = requested_to - requested_from + 1
    links = []
    if available_to < total_items - 1
      links << %(<#{request.url}>; rel="next"; items="#{available_to + 1}-#{finite(available_to + requested_limit)}")
      last_from = ((total_items - 1) / available_limit) * available_limit
      links << %(<#{request.url}>; rel="last"; items="#{last_from}-#{finite(last_from + requested_limit - 1)}")
    end
    if requested_from.positive?
      previous_from = [0, requested_from - [requested_limit, max_range_size].min].max
      links << %(<#{request.url}>; rel="prev"; items="#{previous_from}-#{finite(previous_from + requested_limit - 1)}")
      links << %(<#{request.url}>; rel="first"; items="0-#{finite(requested_limit - 1)}")
    end
    headers["Link"] = links.join(", ") if links.any?
  end

  private

  def finite(n)
    n < Float::INFINITY ? n : ""
  end
end
