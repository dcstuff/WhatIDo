trigger DemoContactTrigger on Contact(before insert) {
  DemoContactTriggerHandler.onHandleInsert(Trigger.new);
}