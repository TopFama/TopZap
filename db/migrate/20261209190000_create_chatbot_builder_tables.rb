class CreateChatbotBuilderTables < ActiveRecord::Migration[7.1]
  def change
    create_table :chatbot_flows do |t|
      t.references :account, null: false, index: true
      t.references :inbox, index: { unique: true }
      t.string :name, null: false
      t.text :description
      t.integer :status, null: false, default: 0
      t.jsonb :graph, null: false, default: {}
      t.jsonb :settings, null: false, default: {}
      t.datetime :published_at
      t.timestamps
    end

    create_table :chatbot_flow_versions do |t|
      t.references :chatbot_flow, null: false, index: false
      t.references :published_by, index: false
      t.integer :number, null: false
      t.jsonb :graph, null: false, default: {}
      t.timestamps
      t.index [:chatbot_flow_id, :number], unique: true
    end

    create_table :chatbot_sessions do |t|
      t.references :account, null: false, index: true
      t.references :chatbot_flow, null: false, index: true
      t.references :chatbot_flow_version, null: false, index: false
      t.references :conversation, null: false, index: { unique: true }
      t.integer :status, null: false, default: 0
      t.string :current_node_id
      t.jsonb :stack, null: false, default: []
      t.jsonb :trail, null: false, default: []
      t.jsonb :variables, null: false, default: {}
      t.datetime :last_activity_at
      t.datetime :unrecognized_at
      t.timestamps
    end

    create_table :chatbot_data_tables do |t|
      t.references :account, null: false, index: false
      t.string :name, null: false
      t.jsonb :columns, null: false, default: []
      t.jsonb :rows, null: false, default: []
      t.timestamps
      t.index [:account_id, :name], unique: true
    end

    create_table :chatbot_database_credentials do |t|
      t.references :account, null: false, index: false
      t.string :name, null: false
      t.string :host, null: false
      t.integer :port, null: false, default: 5432
      t.string :database, null: false
      t.string :username, null: false
      t.text :password
      t.string :ssl_mode, null: false, default: 'prefer'
      t.timestamps
      t.index [:account_id, :name], unique: true
    end
  end
end
