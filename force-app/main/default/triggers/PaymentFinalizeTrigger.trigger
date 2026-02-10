trigger PaymentFinalizeTrigger on Payment_Finalize_Stripe_Reviso__e (after insert) {
    PaymentFinalizeHandler.handle(Trigger.new);
}