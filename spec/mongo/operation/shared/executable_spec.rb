# frozen_string_literal: true

require 'lite_spec_helper'

describe Mongo::Operation::Executable do
  describe '#process_result_for_sdam' do
    let(:operation) { Class.new { include Mongo::Operation::Executable }.new }

    let(:pool) { instance_double(Mongo::Server::ConnectionPool, generation: 2) }

    let(:server) do
      instance_double(
        Mongo::Server,
        pool_internal: pool,
        scan_semaphore: instance_double(Mongo::Semaphore, signal: nil),
        unknown!: nil
      )
    end

    let(:connection) do
      instance_double(Mongo::Server::Connection, server: server, generation: generation, service_id: nil)
    end

    let(:generation) { 2 }

    let(:result) do
      instance_double(
        Mongo::Operation::Result,
        not_master?: true,
        node_recovering?: false,
        node_shutting_down?: false,
        topology_version: nil
      )
    end

    let(:process_result) { operation.send(:process_result_for_sdam, result, connection) }

    it 'marks the server unknown' do
      expect(server).to receive(:unknown!).with(hash_including(keep_connection_pool: true, generation: 2))
      process_result
    end

    context 'when another operation has already marked the server unknown' do
      before do
        allow(server).to receive(:pool).and_raise(Mongo::Error::ServerNotUsable, 'localhost')
      end

      it "does not replace the reply's error" do
        expect { process_result }.not_to raise_error
      end
    end

    context 'when the connection is from an older generation' do
      let(:generation) { 1 }

      it 'does not mark the server unknown' do
        expect(server).not_to receive(:unknown!)
        process_result
      end
    end
  end
end
