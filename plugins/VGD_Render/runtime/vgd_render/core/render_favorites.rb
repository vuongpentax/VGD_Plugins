# encoding: UTF-8
require 'json'
require 'fileutils'
require_relative 'render_library'

module VGD
  module Render
    # Mục yêu thích của thư viện (từ 0.20.0-beta.35, như D5): đánh sao vật liệu, HDRI, mô hình; lưu trên máy (không theo
    # model) trong favorites.json cạnh các thư mục tải về (RenderLibrary.root). Mỗi mục giữ đủ để hiện và tải lại mà không
    # cần tìm: nguồn, mã, tên, ảnh nhỏ, địa chỉ tải (ambientCG). Địa chỉ tải còn được kiểm lại lúc tải (Dialog#library_get).
    module RenderFavorites
      FILE = 'favorites.json'.freeze
      MAX_ITEMS = 500
      MAX_NAME = 200
      MAX_URL = 500

      def self.path
        File.join(RenderLibrary.root, FILE)
      end

      def self.read
        return [] unless File.file?(path)
        data = JSON.parse(File.read(path, encoding: 'UTF-8'))
        clean(data.is_a?(Hash) ? data['items'] : nil)
      rescue JSON::ParserError, SystemCallError
        []
      end

      # Ghi qua file tạm rồi đổi tên (không để file dở nếu SketchUp tắt giữa chừng).
      def self.write(items)
        data = clean(items)
        FileUtils.mkdir_p(File.dirname(path))
        temp = "#{path}.tmp"
        File.write(temp, JSON.generate('items' => data))
        File.rename(temp, path)
        data
      end

      def self.clean(items)
        return [] unless items.is_a?(Array)
        items.map { |item| clean_item(item) }.compact.uniq { |it| [it['source'], it['id']] }.first(MAX_ITEMS)
      end

      def self.clean_item(item)
        return nil unless item.is_a?(Hash)
        source = item['source']
        id = item['id']
        return nil unless RenderLibrary::SOURCES.include?(source) && id.is_a?(String) && id.match?(RenderLibrary::ID_PATTERN)
        out = { 'source' => source, 'id' => id, 'name' => (item['name'].is_a?(String) ? item['name'] : id)[0, MAX_NAME],
                'thumb' => https?(item['thumb']) ? item['thumb'] : '' }
        return out unless source == 'ambientcg'
        zip = item['zip']
        zip.is_a?(String) && zip.size <= MAX_URL && RenderLibrary.allowed_url?(zip) ? out.merge('zip' => zip) : nil
      end

      def self.https?(url)
        url.is_a?(String) && url.size <= MAX_URL && url.start_with?('https://')
      end
    end
  end
end
