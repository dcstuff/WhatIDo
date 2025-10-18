/**
 * Utility class for handling log analysis and notifications related to What I Do?!.
 * This class provides methods to start log analysis from Salesforce or Slack,
 * create HTTP requests, and send success or failure notifications.
 */
public with sharing class WhatIDoUtils {
  /**
   * The maximum heap size allowed for processing debug logs in bytes.
   * This constant is used to determine if the log being analyzed exceeds the
   * limits set by the Apex runtime. If a log's length exceeds this value,
   * an error message will be returned indicating that the log cannot be analyzed
   * due to size constraints.
   *
   * Usage:
   * - In the {@link WhatIDoAction_AnalyzeUsersMostRecentLog} class, it is checked
   *   to ensure the log length is within acceptable limits before initiating analysis.
   * - In the {@link WhatIDoAction_AnalyzeLogById} class, it serves the same purpose
   *   for logs identified by their Salesforce ID.
   */
  public static final Integer MAX_HEAP_SIZE = 12000000;

  /**
   * Initiates log analysis from Salesforce context.
   * Calls the startAnalysis method with the log ID and null for Slack parameters,
   * allowing the analysis to be processed without Slack integration.
   *
   * @param logId The ID of the log to analyze.
   * @example {@code
   * WhatIDoUtils.startAnalysisFromSalesforce('logId123');
   * }
   */
  public static void startAnalysisFromSalesforce(String logId) {
    startAnalysis(logId, null, null, null, null, null);
  }

  /**
   * Initiates file analysis from a specified file.
   * Calls the startAnalysis method with the provided file parameters.
   *
   * @param fileId The ID of the file to analyze.
   * @param documentId The ID of the document associated with the file.
   * @param fileName The name of the file to analyze.
   * @example {@code
   * WhatIDoUtils.startFileAnalysis('fileId123', 'docId456', 'example.txt');
   * }
   */
  public static void startFileAnalysis(
    Id fileId,
    Id documentId,
    String fileName
  ) {
    startAnalysis(null, fileId, documentId, fileName, null, null);
  }

  /**
   * Initiates log analysis from Slack context. This method retrieves the Slack team
   * and user IDs, then calls the startAnalysis method to enqueue the analysis job.
   * If either Slack ID is missing or an error occurs during retrieval, it sends
   * failure notifications to Salesforce.
   *
   * @param logId The ID of the log to analyze.
   * @throws Exception if there is an error retrieving Slack user ID or sending notifications.
   * @example {@code
   * WhatIDoUtils.startAnalysisFromSlack('logId123');
   * }
   */
  public static void startAnalysisFromSlack(String logId) {
    String slackTeamId = retrieveSlackTeamId();

    if (slackTeamId == null) {
      WhatIDoNotificationHandler.sendFailureNotificationToSalesforce(
        logId,
        null,
        null,
        Label.Error_Missing_Slack_Team_Id
      );
      return;
    }

    String slackUserId;
    try {
      slackUserId = getSlackUserId(logId);
      if (slackUserId == null) {
        WhatIDoNotificationHandler.sendFailureNotificationToSalesforce(
          logId,
          null,
          null,
          Label.Error_Missing_Slack_User_Id
        );
        return;
      }
    } catch (Exception e) {
      WhatIDoNotificationHandler.sendFailureNotificationToSalesforce(
        logId,
        null,
        null,
        e.getMessage()
      );
      return;
    }

    startAnalysis(logId, null, null, null, slackTeamId, slackUserId);
  }

  /**
   * Initiates the analysis of the specified log by delegating the execution to the
   * WhatIDoLogAnalyzer class. This method does not perform the analysis itself but
   * rather enqueues a job for processing the log data.
   *
   * @param logId The ID of the log to analyze.
   * @param fileId The ID of the file to analyze, if applicable.
   * @param documentId The ID of the document associated with the file, if applicable.
   * @param fileName The name of the file to analyze, if applicable.
   * @param slackTeamId The Slack team ID for sending notifications related to the analysis.
   * @param slackUserId The Slack user ID for sending notifications related to the analysis.
   * @throws Exception if there is an error during the job execution.
   */
  static void startAnalysis(
    String logId,
    Id fileId,
    Id documentId,
    String fileName,
    String slackTeamId,
    String slackUserId
  ) {
    WhatIDoLogAnalyzer.execute(
      logId,
      fileId,
      documentId,
      fileName,
      slackTeamId,
      slackUserId
    );
  }

  /**
   * Retrieves the Slack team ID from organization settings.
   *
   * @return String The Slack team ID or null if not set.
   */
  public static String retrieveSlackTeamId() {
    return WhatIDoSettings__c.getOrgDefaults()?.SlackTeamId__c;
  }

  /* Retrieves the Slack user ID based on the user's email.
   *
   * @param logId The ID of the log being analyzed.
   * @return String The Slack user ID or null if not found or an error occurs.
   */
  public static String getSlackUserId(Id logId) {
    Http http = new Http();
    HttpRequest req = new HttpRequest();
    req.setEndpoint(
      'callout:Slack_API/users.lookupByEmail?email=' + UserInfo.getUserEmail()
    );
    req.setMethod('GET');
    HttpResponse res = http.send(req);

    LookupByEmailResponse lookup = (LookupByEmailResponse) JSON.deserialize(
      res.getBody(),
      LookupByEmailResponse.class
    );
    return lookup?.user?.enterprise_user?.id;
  }

  /**
   * Sends a structured message to a specified Slack channel using the Slack API.
   * This method formats the message into blocks, which can include headers, sections, and actions.
   *
   * @param slackUserId The Slack user ID to whom the message will be sent.
   * @param slackTeamId The Slack team ID for the associated team.
   * @param blocks A list of blocks that make up the message to be sent to Slack.
   * @throws Exception if there is an error during the HTTP callout to Slack.
   * @example {@code
   * WhatIDoUtils.sendBlocksToSlack(slackUserId, slackTeamId, blocks);
   * }
   */
  public static void sendBlocksToSlack(
    String slackUserId,
    String slackTeamId,
    List<Map<String, Object>> blocks
  ) {
    Http http = new Http();
    HttpRequest req = new HttpRequest();
    req.setEndpoint('callout:Slack_API/chat.postMessage');
    req.setMethod('POST');
    req.setHeader('Content-Type', 'application/json');

    Map<String, Object> body = new Map<String, Object>{
      'channel' => slackUserId,
      'team_id' => slackTeamId,
      'blocks' => blocks
    };

    req.setBody(JSON.serialize(body));
    http.send(req);
  }

  /**
   * Inner class representing the response structure for Slack user lookup by email.
   */
  class LookupByEmailResponse {
    SlackUser user;
  }

  /**
   * Inner class representing a Slack user.
   */
  class SlackUser {
    EnterpriseUser enterprise_user;
  }

  /**
   * Inner class representing an enterprise user in Slack.
   */
  class EnterpriseUser {
    String id;
  }
}