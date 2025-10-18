/**
 * A utility class that provides a method to retrieve the ID of the currently running user.
 *
 * This class includes the following functionality:
 * - A single invocable method to return the user ID of the user executing the code.
 *
 * Usage:
 * This method can be invoked from process builders, flows, or Agentforce Agent actions to obtain the running user's ID.
 *
 * @see UserInfo
 *
 * Example:
 * {@code
 * List<String> userId = WhatIDoAction_GetRunningUserId.getRunningUserId(new List<String>());
 * }
 */
public with sharing class WhatIDoAction_GetRunningUserId {
  /**
   * Retrieves the ID of the currently running user.
   *
   * @param ignoredInputs A list of ignored inputs, not used in this method. This parameter is required for the invocable method signature.
   * @return A list containing the user ID of the user executing the code.
   *
   * @example
   * {@code
   * List<String> userId = WhatIDoAction_GetRunningUserId.getRunningUserId(new List<String>());
   * }
   */
  @InvocableMethod(
    label='Get the running user id'
    description='Returns the id of the running user'
  )
  public static List<String> getRunningUserId(List<String> ignoredInputs) {
    return new List<String>{ UserInfo.getUserId() };
  }
}