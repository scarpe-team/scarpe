# frozen_string_literal: true

require "test_helper"

class TestScarpeErrors < ScarpeTest
  def test_errors_are_namespaced
    assert_operator Scarpe::Errors::UnexpectedFiberTransferError, :<, Scarpe::Error
    assert_equal Scarpe::Errors::JSEvalError, Scarpe::Errors::JSRuntimeError.superclass

    Scarpe::Errors.constants.each do |name|
      refute Scarpe.const_defined?(name, false), "Scarpe::#{name} should be defined under Scarpe::Errors"
    end
  end
end
