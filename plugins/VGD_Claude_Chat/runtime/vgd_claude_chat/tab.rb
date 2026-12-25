# encoding: UTF-8

module VGD
  module ClaudeChat
    # Một file đang mở và mọi thứ của khung chat gắn với file đó: đoạn chat, tin gõ dở, phần hoàn tác, cấp Plan.
    # Từ SketchUp 2027 một cửa sổ mở được nhiều file bằng tab, mỗi tab là một model riêng; bản cũ thì luôn chỉ có một Tab.
    class Tab
      # SketchUp mở nhiều file cùng lúc bằng tab từ bản này
      TABS_FROM = 27

      # Sketchup.mdi? có từ 2026.2, nhưng tài liệu không nói rõ trên Windows nó trả gì, nên từ 2027 thì luôn coi là có tab.
      # Bản cũ hơn trên Windows chỉ mở một file
      def self.multi?
        return true if Sketchup.respond_to?(:mdi?) && Sketchup.mdi? == true

        Sketchup.respond_to?(:version) && Sketchup.version.to_i >= TABS_FROM
      end

      def self.blank_draft
        { 'text' => '', 'images' => [], 'files' => [], 'spoken' => false }
      end

      attr_reader :id, :undo
      # planned: kế hoạch vừa viết xong, chờ bấm làm. seen: model lúc bot làm xong lượt trước (changes.rb)
      attr_accessor :model, :path, :data, :draft, :plan, :planned, :seen

      # data: đoạn chat dùng chung khi file này đang có ở một tab khác. id, draft: giữ lại khi mở file khác trong cùng một khung
      def initialize(model, data: nil, id: nil, draft: nil)
        @model = model
        @path = model ? model.path.to_s : ''
        @data = data || Store.load_chat(@path)
        @data['id'] ||= SecureRandom.hex(6)
        @data['sessions'] ||= {}
        @data['old'] ||= []
        @id = id || SecureRandom.hex(4)
        @draft = draft || self.class.blank_draft
        @undo = TurnUndo.new
      end

      # File còn mở
      def open?
        @model.nil? || @model.valid?
      end

      # Đúng tab đang mở trong SketchUp
      def here?
        @model.equal?(Sketchup.active_model || nil)
      end

      def save
        Store.save_chat(@path, @data)
      end

      def name
        @path.empty? ? 'Model chưa lưu' : File.basename(@path)
      end
    end
  end
end
