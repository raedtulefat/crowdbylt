class AddPiCommandTicketMetadataToCrowdbyltBuildRuns < ActiveRecord::Migration[7.1]
  def change
    unless column_exists?(:crowdbylt_build_runs, :pi_command_ticket_id)
      add_column :crowdbylt_build_runs, :pi_command_ticket_id, :string
    end

    unless column_exists?(:crowdbylt_build_runs, :pi_command_project_id)
      add_column :crowdbylt_build_runs, :pi_command_project_id, :string
    end

    unless index_exists?(:crowdbylt_build_runs, :pi_command_ticket_id)
      add_index :crowdbylt_build_runs, :pi_command_ticket_id
    end

    unless index_exists?(:crowdbylt_build_runs, :pi_command_project_id)
      add_index :crowdbylt_build_runs, :pi_command_project_id
    end
  end
end
