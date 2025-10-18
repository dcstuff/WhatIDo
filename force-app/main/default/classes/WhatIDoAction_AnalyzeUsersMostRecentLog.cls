/**
 * A utility class designed to analyze the most recent debug log of a specified user.
 * This class provides an invocable method that can be used in process builders,
 * flows, or Agentforce Agent actions.
 *
 * The analysis can be initiated from either Salesforce or Slack, depending on the request.
 *
 * Example:
 * {@code
 * List<String> result = WhatIDoAction_AnalyzeUsersMostRecentLog.analyzeLog(new List<LogRequest>{ new LogRequest(userId: '005XXXXXXXXXXXX', isFromSlack: false) });
 * }
 *
 * Note:
 * The method returns a message indicating whether the analysis is in progress, if no debug log was found,
 * or if the log exceeds the maximum Apex heap size.
 *
 * The LogRequest inner class encapsulates the input parameters required for the analysis:
 * - userId: The Salesforce ID of the user whose debug log is to be analyzed (required).
 * - isFromSlack: A boolean indicating if the request originates from Slack (optional).
 */
public with sharing class WhatIDoAction_AnalyzeUsersMostRecentLog {
  /**
   * Analyzes the most recent debug log for the specified user.
   *
   * @param requests A list of {@link LogRequest} objects containing the parameters for the analysis.
   * @return A list of strings indicating the result of the analysis process.
   *         The first element will be 'Analysis in progress!' if successful, or 'No debug log found' if no logs are available,
   *         or 'Log exceeds maximum heap size' if the log is too large to analyze.
   * @throws QueryException if there is an issue querying the ApexLog object.
   * @throws QueryException if there is an issue querying the ApexLog object.
   *
   * @example
   * {@code
   * List<String> result = WhatIDoAction_AnalyzeUsersMostRecentLog.analyzeLog(new List<LogRequest>{ new LogRequest(userId: '005XXXXXXXXXXXX', isFromSlack: false) });
   * }
   */
  @InvocableMethod(
    label='Analyze the given user\'s most recent debug log'
    description='Given a user ID, this method initiates the analysis of the user\'s most recent debug log. It returns a status message indicating whether the analysis has started successfully. If no log body is found, it will indicate that the user hasn\'t performed any actions recently. If the log exceeds the maximum Apex heap size, an error message will be returned.'
  )
  public static List<String> analyzeLog(List<LogRequest> requests) {
    LogRequest req = requests[0];
    Id userId = req.userId;

    try {
      ApexLog log = [
        SELECT LogLength
        FROM ApexLog
        WHERE LogUserId = :userId
        ORDER BY StartTime DESC
        LIMIT 1
      ];

      if (log.LogLength > WhatIDoUtils.MAX_HEAP_SIZE) {
        return new List<String>{ Label.Error_Heap_Size_In_Action };
      }

      if (req?.isFromSlack == true) {
        WhatIDoUtils.startAnalysisFromSlack(log.Id);
      } else {
        WhatIDoUtils.startAnalysisFromSalesforce(log.Id);
      }

      return new List<String>{ 'Analysis in progress!' };
    } catch (QueryException e) {
      return new List<String>{ 'No debug log found' };
    }
  }

  public class LogRequest {
    @InvocableVariable(
      label='User ID'
      description='The Salesforce ID of the user whose debug log is to be analyzed.'
      required=true
    )
    public String userId;

    @InvocableVariable(
      label='Is From Slack'
      description='Indicates if the request originates from Slack.'
      required=false
    )
    public Boolean isFromSlack;
  }
}