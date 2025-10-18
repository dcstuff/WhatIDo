public with sharing class WhatIDoAction_GetTasks {
  @InvocableMethod(
    label='Get "What I Do" Tasks'
    description='Retrieves all Tasks of Type "What I Do" for the given user.'
  )
  public static List<List<Task>> getTasks(List<String> ignoredInputs) {
    return new List<List<Task>>{
      [
        SELECT Id, Subject, Status, Priority, CreatedDate
        FROM Task
        WHERE Type = 'What I Do' AND OwnerId = :UserInfo.getUserId()
        ORDER BY CreatedDate DESC
      ]
    };
  }
}