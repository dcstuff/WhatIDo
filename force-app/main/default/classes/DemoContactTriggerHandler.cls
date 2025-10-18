public with sharing class DemoContactTriggerHandler {
  public static void onHandleInsert(List<Contact> contacts) {
    for (Contact c : contacts) {
      if (c.FirstName.getLevenshteinDistance('Bob') > 1) {
        throw new NameNotCloseEnoughToBobException();
      }
    }
  }

  public class NameNotCloseEnoughToBobException extends Exception {
  }
}