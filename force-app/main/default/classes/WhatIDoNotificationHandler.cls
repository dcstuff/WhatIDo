/**
 * WhatIDoNotificationHandler is a utility class for handling notifications related to log analysis.
 * It provides methods to send success and failure notifications to both Salesforce users and Slack.
 *
 * This class includes the following functionalities:
 * - Sending success notifications when a log has been successfully analyzed.
 * - Sending failure notifications to inform users of errors encountered during log analysis.
 * - Handling notifications differently based on the source (Salesforce or Slack).
 *
 * Usage:
 * Call the appropriate static methods to send notifications based on the outcome of log analysis.
 *
 * Example:
 * {@code
 * WhatIDoNotificationHandler.sendSuccessNotificationToSalesforce(logId, fileName, analysisId);
 * WhatIDoNotificationHandler.sendFailureNotificationToSalesforce(logId, fileName, analysisId, errorMessage);
 * }
 */
public with sharing class WhatIDoNotificationHandler {
  /**
   * Sends a success notification to the user indicating that the log has been analyzed.
   *
   * @param logId The ID of the log that was analyzed.
   * @param fileName The name of the file associated with the log, if applicable.
   * @param analysisId The ID of the analysis record.
   * @throws QueryException if the CustomNotificationType cannot be found.
   * @example {@code
   * WhatIDoNotificationHandler.sendSuccessNotificationToSalesforce('logId123', 'example.txt', 'analysisId456');
   * }
   */
  public static void sendSuccessNotificationToSalesforce(
    Id logId,
    String fileName,
    Id analysisId
  ) {
    CustomNotificationType notificationType = [
      SELECT Id
      FROM CustomNotificationType
      WHERE DeveloperName = 'WhatIDo'
    ];

    Messaging.CustomNotification notification = new Messaging.CustomNotification();

    if (fileName == null) {
      notification.setTitle(
        String.format(
          Label.Success_Notification_Title,
          new List<Object>{ logId }
        )
      );
    } else {
      notification.setTitle(
        String.format(
          Label.Success_Notification_Title_File,
          new List<Object>{ fileName }
        )
      );
    }
    notification.setBody(Label.Success_Notification_Body);

    notification.setNotificationTypeId(notificationType.Id);
    notification.setTargetId(analysisId);

    notification.send(new Set<String>{ UserInfo.getUserId() });
  }

  /**
   * Sends a failure notification to Salesforce indicating that the log analysis failed.
   *
   * @param logId The ID of the log that failed to analyze.
   * @param fileName The name of the file associated with the log, if applicable.
   * @param analysisId The ID of the analysis record, if available.
   * @param errorMessage The error message detailing the failure.
   * @throws Exception if an error occurs while sending the notification.
   * @example {@code
   * WhatIDoNotificationHandler.sendFailureNotificationToSalesforce('logId123', 'example.txt', 'analysisId456', 'An error occurred.');
   * }
   */
  public static void sendFailureNotificationToSalesforce(
    Id logId,
    String fileName,
    Id analysisId,
    String errorMessage
  ) {
    sendFailureNotification(logId, fileName, analysisId, errorMessage, false);
  }

  /**
   * Sends a failure notification to Slack indicating that the log analysis failed.
   *
   * @param logId The ID of the log that failed to analyze.
   * @param analysisId The ID of the analysis record, if available.
   * @param errorMessage The error message detailing the failure.
   * @throws Exception if an error occurs while sending the notification.
   * @example {@code
   * WhatIDoNotificationHandler.sendFailureNotificationToSlack('logId123', 'analysisId456', 'An error occurred.');
   * }
   */
  public static void sendFailureNotificationToSlack(
    Id logId,
    Id analysisId,
    String errorMessage
  ) {
    sendFailureNotification(logId, null, analysisId, errorMessage, true);
  }

  /**
   * Sends a failure notification to the user indicating that the log analysis failed.
   *
   * @param logId The ID of the log that failed to analyze.
   * @param fileName The name of the file associated with the log, if applicable.
   * @param analysisId The ID of the analysis record, if available.
   * @param errorMessage The error message detailing the failure.
   * @param isFromSlack Indicates if the notification is sent from Slack.
   * @throws Exception if an error occurs while sending the notification.
   */
  static void sendFailureNotification(
    Id logId,
    String fileName,
    Id analysisId,
    String errorMessage,
    Boolean isFromSlack
  ) {
    System.debug(LoggingLevel.ERROR, errorMessage);

    String body;
    if (fileName == null) {
      body =
        String.format(
          Label.Error_Notification_Prefix,
          new List<Object>{ logId }
        ) +
        '.\n' +
        errorMessage;
    } else {
      body =
        String.format(
          Label.Error_Notification_Prefix_File,
          new List<Object>{ fileName }
        ) +
        '.\n' +
        errorMessage;
    }

    if (analysisId != null) {
      body += '\n\n' + Label.Partial_analysis;
    }

    if (isFromSlack) {
      return;
    }

    CustomNotificationType notificationType = [
      SELECT Id
      FROM CustomNotificationType
      WHERE DeveloperName = 'WhatIDo'
    ];

    Messaging.CustomNotification notification = new Messaging.CustomNotification();

    notification.setTitle(Label.Error);
    notification.setBody(body);

    notification.setNotificationTypeId(notificationType.Id);

    final Id dummyTarget = '000000000000000AAA';
    notification.setTargetId(analysisId ?? dummyTarget);

    notification.send(new Set<String>{ UserInfo.getUserId() });
  }
}