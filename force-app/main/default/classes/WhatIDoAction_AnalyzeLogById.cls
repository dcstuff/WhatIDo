/**
 * A utility class designed to initiate the analysis
 * of a specified debug log based on its Salesforce ID. This class provides an invocable
 * method that can be used in process builders, flows, or Agentforce Agent actions.
 *
 * The analysis can be initiated from either Salesforce or Slack, depending on the request.
 *
 * Example:
 * {@code
 * List<String> result = WhatIDoAction_AnalyzeLogById.analyzeLog(new List<LogRequest>{ new LogRequest(logId: '07LXXXXXXXXXXXX', isFromSlack: false) });
 * }
 *
 * Note:
 * The method returns a message indicating whether the analysis has started successfully or if no debug log was found,
 * or if the log exceeds the maximum Apex heap size.
 *
 * The LogRequest inner class encapsulates the input parameters required for the analysis:
 * - logId: The Salesforce ID of the debug log to be analyzed (required).
 * - isFromSlack: A boolean indicating if the request originates from Slack (optional).
 */
public with sharing class WhatIDoAction_AnalyzeLogById {
  /**
   * Analyzes the debug log specified by the log ID.
   *
   * @param requests A list of {@link LogRequest} objects containing the parameters for the analysis.
   * @return A list of strings indicating the result of the analysis process.
   *         The first element will be 'Analysis in progress!' if successful, 'No debug log found' if no logs are available,
   *         or 'Log exceeds maximum heap size' if the log is too large to analyze.
   * @throws QueryException if there is an issue querying the ApexLog object.
   *
   * @example
   * {@code
   * List<String> result = WhatIDoAction_AnalyzeLogById.analyzeLog(new List<LogRequest>{ new LogRequest(logId: '07LXXXXXXXXXXXX', isFromSlack: false) });
   * }
   */
  @InvocableMethod(
    label='Analyze the given debug log'
    description='Given a log id, kickoff the analysis of the debug log body. Return whether the analysis starts successfully. If no log body is found, simply say that the log either doesn\'t or never existed. If the log exceeds the maximum Apex heap size, an error message will be returned.'
  )
  public static List<String> analyzeLog(List<LogRequest> requests) {
    LogRequest req = requests[0];
    Id logId = req.logId;

    try {
      ApexLog log = [
        SELECT LogLength
        FROM ApexLog
        WHERE Id = :logId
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
      label='Log ID'
      description='The Salesforce ID of the debug log to be analyzed.'
      required=true
    )
    public String logId;

    @InvocableVariable(
      label='Is From Slack'
      description='Indicates if the request originates from Slack.'
      required=false
    )
    public Boolean isFromSlack;
  }
}