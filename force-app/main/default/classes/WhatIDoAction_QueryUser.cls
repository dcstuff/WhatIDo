/**
 * A utility class designed to retrieve user records based on the name provided in the input.
 * This class provides an invocable method that can be used in process builders,
 * flows, or Agentforce Agent actions.
 *
 * The method returns a list of user records whose names match the input criteria.
 *
 * Example:
 * {@code
 * List<List<User>> users = WhatIDoAction_QueryUser.retrieveUsers(new List<UserRequest>{ new UserRequest(name: 'Timmy') });
 * }
 *
 * Note:
 * The method returns a list of users matching the name. If no users are found, it will return an empty list.
 *
 * The UserRequest inner class encapsulates the input parameters required for the retrieval:
 * - name: The name of the user whose record is to be retrieved (required).
 */
public with sharing class WhatIDoAction_QueryUser {
  /**
   * Retrieves user records whose names match the input criteria.
   *
   * @param requests A list of {@link UserRequest} objects containing the parameters for the user retrieval.
   * @return A list of lists containing user records matching the provided name.
   *         If no users match, an empty list will be returned.
   * @throws QueryException if there is an issue querying the User object.
   *
   * @example
   * {@code
   * List<List<User>> users = WhatIDoAction_QueryUser.retrieveUsers(new List<UserRequest>{ new UserRequest(name: 'Timmy') });
   * }
   */
  @InvocableMethod(
    label='Retrieve Users by Name'
    description='Returns user records whose names match the provided input. This method can be used in process builders, flows, or Agentforce Agent actions.'
  )
  public static List<List<User>> retrieveUsers(List<UserRequest> requests) {
    UserRequest req = requests[0];
    String name = '%' + req.name + '%';

    try {
      return new List<List<User>>{
        [SELECT Id, Name FROM User WHERE Name LIKE :name ORDER BY Name]
      };
    } catch (QueryException e) {
      return null;
    }
  }

  public class UserRequest {
    @InvocableVariable(
      label='Name'
      description='The Name of the user whose record is to be retrieved.'
      required=true
    )
    public String name;
  }
}