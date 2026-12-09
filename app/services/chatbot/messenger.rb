# Sends the chatbot's replies into the conversation. The channel delivers them as usual:
# WhatsApp Cloud turns `input_select` into a native list/buttons; every other channel
# (Evolution, API, web widget) gets a numbered text menu the customer answers by typing.
class Chatbot::Messenger
  BACK_KEY = '0'.freeze

  def initialize(session)
    @session = session
    @flow = session.chatbot_flow
    @conversation = session.conversation
  end

  def text(content)
    return if content.blank?

    create_message(content: interpolate(content))
  end

  # options: [{ 'key' => '1', 'label' => 'Falar com vendedor', 'description' => '...' }]
  def menu(content, options, back:)
    options += [{ 'key' => BACK_KEY, 'label' => I18n.t('chatbot.back_option') }] if back
    if @flow.native_menu?
      create_message(content: interpolate(content), content_type: 'input_select',
                     content_attributes: { items: options.map { |o| native_item(o) } })
    else
      create_message(content: numbered_text(interpolate(content), options))
    end
  end

  def link(label, url)
    create_message(content: "👉 #{interpolate(label)}: #{interpolate(url)}")
  end

  def contact(name, phone)
    digits = interpolate(phone).gsub(/\D/, '')
    create_message(content: "📇 *#{interpolate(name)}*\n+#{digits}\nhttps://wa.me/#{digits}")
  end

  def private_note(content)
    Messages::MessageBuilder.new(nil, @conversation, { content: content, private: true }).perform
  end

  def interpolate(template)
    template.to_s.gsub(/\{\{\s*([\w.]+)\s*\}\}/) { lookup(Regexp.last_match(1)).to_s }
  end

  def interpolate_row_list(rows, template)
    return '' if template.blank?

    rows.map { |row| template.gsub(/\{\{\s*(\w+)\s*\}\}/) { row[Regexp.last_match(1)].to_s } }.join("\n")
  end

  private

  def lookup(path)
    return @conversation.contact.name if path == 'contact.name'
    return @conversation.contact.phone_number if path == 'contact.phone'

    @session.variables.dig(*path.split('.'))
  end

  def native_item(option)
    { title: option['label'].truncate(Chatbot::GraphValidator::MAX_OPTION_LABEL), value: option['key'],
      description: option['description'].presence }.compact
  end

  def numbered_text(content, options)
    lines = options.map do |o|
      line = "*#{o['key']}* - #{o['label']}"
      o['description'].present? ? "#{line} (#{o['description']})" : line
    end
    "#{content}\n\n#{lines.join("\n")}\n\n_#{I18n.t('chatbot.type_option_number')}_"
  end

  def create_message(params)
    sleep(@flow.setting(:reply_delay_ms).to_i / 1000.0) if @sent_any
    @sent_any = true
    Messages::MessageBuilder.new(nil, @conversation,
                                 params.merge(content_attributes: (params[:content_attributes] || {}).merge(chatbot_flow_id: @flow.id)))
                            .perform
  end
end
