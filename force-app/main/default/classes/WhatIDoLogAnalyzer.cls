/**
 * A utility class for analyzing Apex logs in Salesforce.
 * It provides methods to execute log analysis and retrieve the Tooling API URI.
 *
 * This class includes the following functionality:
 * - Execute log analysis for a specified log ID and send notifications to Slack if required.
 * - Retrieve the Tooling API URI for making API calls.
 *
 * @see WhatIDoLogChunkProcessor
 * @see WhatIDoNotificationHandler
 */
public with sharing class WhatIDoLogAnalyzer {
  /**
   * Executes the log analysis for the specified log ID and optionally sends notifications to Slack.
   *
   * @param logId The ID of the log to analyze. This must be a valid log ID.
   * @param fileId The ID of the file containing log data, or null if the log should be fetched from the ApexLog.
   * @param documentId The ID of the document to delete after processing, or null if not applicable.
   * @param fileName The name of the file to be used in notifications.
   * @param slackTeamId The ID of the Slack team to send notifications to, or null if no notification is needed.
   * @param slackUserId The ID of the Slack user to send notifications to, or null if no notification is needed.
   * @throws Exception if there is an error during the log analysis process.
   *
   * @example
   * {@code
   * WhatIDoLogAnalyzer.execute('logId123', null, null, 'ApexLog_123.log', 'slackTeamId123', 'slackUserId123');
   * }
   */
  @future(callout=true)
  public static void execute(
    String logId,
    Id fileId,
    Id documentId,
    String fileName,
    String slackTeamId,
    String slackUserId
  ) {
    try {
      Blob logBody;

      if (fileId == null) {
        ApexLog log = [SELECT Id FROM ApexLog WHERE Id = :logId];

        final String logBodyQuery = '/sobjects/ApexLog/{0}/Body/';

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:WhatIDo' + getToolingApiUri());
        req.setHeader('Content-Type', 'application/json');
        req.setMethod('GET');

        String path = String.format(logBodyQuery, new List<String>{ logId });
        req.setEndpoint(req.getEndpoint() + path);

        logBody = new Http().send(req).getBodyAsBlob();
      } else {
        logBody = [
          SELECT VersionData
          FROM ContentVersion
          WHERE Id = :fileId
        ]
        .VersionData;

        try {
          delete [
            SELECT Id
            FROM ContentDocument
            WHERE Id = :documentId
          ];
        } catch (DmlException dmlEx) {
          // Shouldn't happen, but if it does, we don't want to fail the whole process
        }
      }

      Integer totalLength = EncodingUtil.base64Encode(logBody).length();
      Integer numberOfChunks = (Integer) Math.ceil(
        totalLength / (Double) WhatIDoLogChunkProcessor.CHUNK_SIZE
      );

      AsyncOptions opts = new AsyncOptions();
      opts.MaximumQueueableStackDepth = numberOfChunks;

      System.enqueueJob(
        new WhatIDoLogChunkProcessor(
          logId,
          fileName,
          logBody,
          totalLength,
          numberOfChunks,
          slackTeamId,
          slackUserId
        ),
        opts
      );
    } catch (Exception e) {
      if (slackTeamId == null) {
        WhatIDoNotificationHandler.sendFailureNotificationToSalesforce(
          logId,
          fileName,
          null,
          e.getMessage()
        );
      } else {
        WhatIDoNotificationHandler.sendFailureNotificationToSlack(
          logId,
          null,
          e.getMessage()
        );
      }
    }
  }

  /**
   * Retrieves the Tooling API URI for making API calls.
   *
   * @return String The URI for the Tooling API.
   */
  static String getToolingApiUri() {
    JSONGenerator gen = JSON.createGenerator(false);
    gen.writeObject(new User(Id = '005000000000000'));
    Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(
      gen.getAsString()
    );
    Map<String, Object> attributes = (Map<String, Object>) result.get(
      'attributes'
    );
    String url = (String) attributes.get('url');
    return url.substringBefore('sobjects') + 'tooling';
  }
}