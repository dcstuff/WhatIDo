/**
 * A utility class designed to manage the retrieval and analysis of Apex debug logs for specific users.
 */
public with sharing class WhatIDoController {
  /**
   * Retrieves a list of Apex logs based on the provided user ID and query limit.
   *
   * @param userId The ID of the user for whom to retrieve debug logs. If null, logs for all users will be retrieved.
   * @param queryLimit The maximum number of logs to retrieve, specified as a string. Must be a positive integer.
   * @return A list of {@link ApexLog} records containing debug log details.
   * @throws Exception if there is an error during the query execution.
   *
   * @example
   * {@code
   * List<ApexLog> logs = WhatIDoController.getDebugLogs(userId, '10');
   * }
   */
  @AuraEnabled(cacheable=true)
  public static List<ApexLog> getDebugLogs(Id userId, String queryLimit) {
    try {
      return Database.query(
        'SELECT Application, LogLength, LogUser.Name, Operation, StartTime, Status ' +
          'FROM ApexLog ' +
          (userId == null ? '' : 'WHERE LogUserId = :userId ') +
          'ORDER BY StartTime DESC ' +
          'LIMIT ' +
          queryLimit
      );
    } catch (Exception e) {
      System.debug(LoggingLevel.ERROR, e);
      throw e;
    }
  }

  /**
   * Initiates the analysis of a specified debug log.
   *
   * @param logId The ID of the debug log to analyze.
   * @throws Exception if there is an error while starting the analysis.
   *
   * @example
   * {@code
   * WhatIDoController.startAnalysis(logId);
   * }
   */
  @AuraEnabled
  public static void startAnalysis(Id logId) {
    try {
      WhatIDoUtils.startAnalysisFromSalesforce(logId);
    } catch (Exception e) {
      System.debug(LoggingLevel.ERROR, e);
      throw e;
    }
  }

  /**
   * Initiates the analysis of a specified file associated with a document.
   *
   * @param fileId The ID of the file to analyze.
   * @param documentId The ID of the document associated with the file.
   * @param fileName The name of the file to be analyzed.
   * @throws Exception if there is an error while starting the file analysis.
   *
   * @example
   * {@code
   * WhatIDoController.startFileAnalysis(fileId, documentId, 'example.txt');
   * }
   */
  @AuraEnabled
  public static void startFileAnalysis(
    Id fileId,
    Id documentId,
    String fileName
  ) {
    try {
      WhatIDoUtils.startFileAnalysis(fileId, documentId, fileName);
    } catch (Exception e) {
      System.debug(LoggingLevel.ERROR, e);
      throw e;
    }
  }
}