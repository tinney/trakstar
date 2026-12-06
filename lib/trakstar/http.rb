require "net/http"
require "json"

module Trakstar
  module Http
    BASE_URL = "https://api.recruiterbox.com/v2"
    LIMIT = 100
    SLEEP_FOR_LIMIT = 0.6 # limit to 100 requests a minute

    class << self
      def get_all(resource, offset: 0, query_params: {})
        wait_for_limit

        params = query_params.map { |key, value| "#{key}=#{value}" }.join("&")
        uri = URI(BASE_URL + resource + "/?limit=#{LIMIT}&offset=#{offset}&#{params}")
        log_request("GET", uri, query_params)

        Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
          # Note: JSON will fail as the response body is just a string
          json = Trakstar.retries_and_backs_off do
            req = Net::HTTP::Get.new(uri)
            req.basic_auth(Trakstar.config.api_token, nil)
            response = http.request(req)
            JSON.parse(response.body)
          end

          if (results = json["objects"])
            current_count = offset + results.count

            if more_pages?(json, current_count, results.count)
              results += get_all(resource, offset: current_count, query_params: query_params)
            end

            return results
          else
            return []
          end
        end
      end

      def get(resource)
        wait_for_limit

        uri = URI(BASE_URL + resource)
        log_request("GET", uri)

        Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
          json = Trakstar.retries_and_backs_off do
            req = Net::HTTP::Get.new(uri)
            req.basic_auth(Trakstar.config.api_token, nil)
            response = http.request(req)
            JSON.parse(response.body)
          end

          json["objects"] || json
        end
      end

      def post(resource, data)
        uri = URI(BASE_URL + resource)
        log_request("POST", uri, data)
        Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
          req = Net::HTTP::Post.new(uri)
          req.basic_auth(Trakstar.config.api_token, nil)
          req.content_type = "application/json; charset=UTF-8"
          req.body = data.to_json

          response = http.request(req)

          if response.code == "201"
            json = parse_body(response.body)
            json["objects"] || json
          else
            raise Trakstar::Error, "Error creating #{resource}: #{response.body}"
          end
        end
      end

      def patch(resource, data)
        uri = URI(BASE_URL + resource)
        log_request("PATCH", uri, data)
        Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
          req = Net::HTTP::Patch.new(uri)
          req.basic_auth(Trakstar.config.api_token, nil)
          req.content_type = "application/json; charset=UTF-8"
          req.body = data.to_json

          response = http.request(req)

          if response.code == "202"
            json = JSON.parse(response.body)
            json["objects"] || json
          else
            raise Trakstar::Error, "Error updating #{resource}: #{response.body}"
          end
        end
      end

      def delete(resource)
        uri = URI(BASE_URL + resource)
        log_request("DELETE", uri)
        Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
          req = Net::HTTP::Delete.new(uri)
          req.basic_auth(Trakstar.config.api_token, nil)

          response = http.request(req)

          if response.code == "204"
            return true
          else
            raise Trakstar::Error, "Error deleting #{resource}: #{response.body}"
          end
        end
      end

      private

      # The /reviews endpoint reports meta.total as the size of the page it
      # just returned rather than the real total, which would stop pagination
      # after one page. A full page therefore also means "keep going", and a
      # short or empty page is what actually ends pagination.
      def more_pages?(json, current_count, page_count)
        return false if page_count.zero?
        return true if page_count == LIMIT

        total = json.dig("meta", "total")
        !total.nil? && total > current_count
      end

      # Some endpoints (notably POST /openings) answer with a success code and
      # an empty body, which JSON.parse would reject.
      def parse_body(body)
        return {} if body.nil? || body.strip.empty?
        JSON.parse(body)
      end

      def log_request(method, uri, attributes = nil)
        return unless Trakstar.config.debug

        message = "[Trakstar] #{method} #{uri}"
        message += " attributes=#{attributes.inspect}" unless attributes.nil?
        Trakstar.config.logger.debug(message)
      end

      def wait_for_limit
        # if request was made less than a second ago, sleep
        return if ENV["TEST_MODE"]
        if @last_request && (Time.now - @last_request) < 1
          puts "Last Request too recent - Waiting to avoid rate limit."
          sleep(SLEEP_FOR_LIMIT)
        end

        @last_request = Time.now
      end
    end
  end
end
