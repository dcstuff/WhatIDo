/**
 * WhatIDoLogChunkProcessor processes log chunks in a queueable manner,
 * allowing for callouts and finalization. It handles the division of log data
 * into manageable chunks for processing and sends analysis results to Slack.
 *
 * This class implements the Queueable interface for asynchronous processing,
 * allows callouts to external services, and manages finalization of jobs.
 *
 * Example:
 * {@code
 * WhatIDoLogChunkProcessor processor = new WhatIDoLogChunkProcessor(logId, logBody, totalLength, numberOfChunks, slackTeamId, slackUserId);
 * System.enqueueJob(processor);
 * }
 */
public class WhatIDoLogChunkProcessor implements Queueable, Database.AllowsCallouts, Finalizer {
  public static final Integer CHUNK_SIZE = 100000;

  Id logId;
  String fileName;
  Blob logBody;
  Integer totalLength;
  Integer startPosition;
  Integer chunkNumber;
  Integer numberOfChunks;
  String slackTeamId;
  String slackUserId;
  Id analysisId;
  String errorType;

  /**
   * Constructor for WhatIDoLogChunkProcessor.
   *
   * @param logId The ID of the log being processed.
   * @param fileName The name of the file associated with the log.
   * @param logBody The body of the log as a Blob.
   * @param totalLength Total length of the log.
   * @param numberOfChunks Total number of chunks to process.
   * @param slackTeamId Slack team ID for notifications.
   * @param slackUserId Slack user ID for notifications.
   */
  public WhatIDoLogChunkProcessor(
    Id logId,
    String fileName,
    Blob logBody,
    Integer totalLength,
    Integer numberOfChunks,
    String slackTeamId,
    String slackUserId
  ) {
    this(
      logId,
      fileName,
      logBody,
      totalLength,
      0,
      1,
      numberOfChunks,
      slackTeamId,
      slackUserId,
      null,
      null
    );
  }

  /**
   * Constructor for WhatIDoLogChunkProcessor with additional parameters.
   *
   * @param logId The ID of the log being processed.
   * @param fileName The name of the file associated with the log.
   * @param logBody The body of the log as a Blob.
   * @param totalLength Total length of the log.
   * @param startPosition Starting position of the current chunk.
   * @param chunkNumber The current chunk number being processed.
   * @param numberOfChunks Total number of chunks to process.
   * @param slackTeamId Slack team ID for notifications.
   * @param slackUserId Slack user ID for notifications.
   * @param analysisId ID for the analysis related to the log.
   * @param errorType The type of error extracted from the log analysis, if available.
   */
  WhatIDoLogChunkProcessor(
    Id logId,
    String fileName,
    Blob logBody,
    Integer totalLength,
    Integer startPosition,
    Integer chunkNumber,
    Integer numberOfChunks,
    String slackTeamId,
    String slackUserId,
    Id analysisId,
    String errorType
  ) {
    this.logId = logId;
    this.fileName = fileName;
    this.logBody = logBody;
    this.totalLength = totalLength;
    this.startPosition = startPosition;
    this.chunkNumber = chunkNumber;
    this.numberOfChunks = numberOfChunks;
    this.slackTeamId = slackTeamId;
    this.slackUserId = slackUserId;
    this.analysisId = analysisId;
  }

  /**
   * Processes a chunk of the log, sends it to Slack if a user ID is provided,
   * and enqueues the next chunk if there are more to process.
   *
   * @param ctx The context for the queueable job execution.
   * @throws Exception if an error occurs during processing.
   */
  public void execute(QueueableContext ctx) {
    try {
      System.attachFinalizer(this);

      Integer endPosition = getEndPosition();

      String chunk =
        '*** ' +
        chunkNumber +
        '/' +
        numberOfChunks +
        ' ***\n\n' +
        retrieveChunk(endPosition);

      String analysis = analyzeLog(chunk);

      Boolean errorAdded = false;
      String errorSource;

      if (errorType == null) {
        errorType = extractValue(analysis, 'ErrorType');
        errorSource = extractValue(analysis, 'ErrorSource');

        if (errorType != null) {
          errorAdded = true;
        }
      }

      if (analysisId == null || errorAdded) {
        upsertParentAnalysisRecord(errorSource);
      }

      insertChunkResult(
        endPosition,
        chunk.substringAfter(' ***\n\n'),
        analysis
      );

      if (slackUserId != null && analysisId != null) {
        WhatIDoSlackAnalysisSendifier.sendAnalysisToSlack(
          logId,
          fileName,
          numberOfChunks,
          chunkNumber,
          slackUserId,
          slackTeamId,
          analysis,
          analysisId
        );
      }

      if (endPosition < totalLength) {
        startPosition = endPosition;
        chunkNumber++;

        System.enqueueJob(this);
      } else if (slackUserId == null) {
        WhatIDoNotificationHandler.sendSuccessNotificationToSalesforce(
          logId,
          fileName,
          analysisId
        );
      }
    } catch (Exception e) {
      sendFailureNotification(e.getMessage());
    }
  }

  /**
   * Analyzes the given log chunk and returns the generated analysis.
   * The log body is passed to the 'AnalyzeDebugLog' prompt template for analysis.
   *
   * @param logBody The log chunk to analyze.
   * @return String The analysis result of the log chunk.
   * @throws Exception if there is an error during analysis.
   */
  String analyzeLog(String logBody) {
    ConnectApi.EinsteinPromptTemplateGenerationsInput promptGenerationsInput = new ConnectApi.EinsteinPromptTemplateGenerationsInput();
    promptGenerationsInput.isPreview = false;

    ConnectApi.WrappedValue logBodyWrappedValue = new ConnectApi.WrappedValue();
    logBodyWrappedValue.value = logBody;

    promptGenerationsInput.inputParams = new Map<String, ConnectApi.WrappedValue>{
      'Input:LogBody' => logBodyWrappedValue
    };

    promptGenerationsInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
    promptGenerationsInput.additionalConfig.applicationName = 'PromptTemplateGenerationsInvocable';

    ConnectApi.EinsteinPromptTemplateGenerationsRepresentation generationsOutput = ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
      'AnalyzeDebugLog',
      promptGenerationsInput
    );

    return generationsOutput.generations[0].text;
  }

  /**
   * Creates or updates an Analysis record associated with the log being processed.
   * If an analysis ID is provided, it updates the existing record; otherwise, it creates a new one.
   *
   * @param errorSource The source of the error extracted from the log analysis, used to populate the ErrorSource__c field of the Analysis record.
   * @throws DmlException if there is an error inserting or updating the analysis record.
   */
  void upsertParentAnalysisRecord(String errorSource) {
    Analysis__c a = new Analysis__c(
      Id = analysisId,
      LogId__c = logId,
      FileName__c = fileName,
      ErrorType__c = errorType,
      ErrorSource__c = errorSource
    );
    upsert a;
    analysisId = a.Id;
  }

  /**
   * Inserts a ChunkResult record for the processed log chunk.
   *
   * @param endPosition The end position of the current chunk.
   * @param chunk The log chunk being processed.
   * @param analysis The analysis result for the chunk.
   * @throws DmlException if there is an error inserting the chunk result record.
   */
  void insertChunkResult(Integer endPosition, String chunk, String analysis) {
    insert new ChunkResult__c(
      Name = 'CR-' + chunkNumber,
      LogId__c = logId,
      FileName__c = fileName,
      ChunkStart__c = startPosition,
      ChunkEnd__c = endPosition,
      Content__c = chunk,
      Analysis__c = analysis,
      ParentAnalysis__c = analysisId
    );
  }

  /**
   * Handles the finalization of the queueable job, checking for success or failure,
   * and sending notifications as necessary.
   *
   * @param ctx The context for the finalizer execution.
   */
  public void execute(FinalizerContext ctx) {
    String parentJobId = ctx.getAsyncApexJobId();

    if (ctx.getResult() == ParentJobResult.SUCCESS) {
      return;
    }

    String errorMessage = String.format(
      Label.Error_Queueable_Failure,
      new List<Object>{ parentJobId, ctx.getException().getMessage() }
    );
    sendFailureNotification(errorMessage);
  }

  /**
   * Calculates the end position for the current chunk based on the start position and chunk size.
   *
   * @return Integer The end position of the current chunk.
   */
  Integer getEndPosition() {
    return Math.min(startPosition + CHUNK_SIZE, totalLength);
  }

  /**
   * Retrieves and decodes the log chunk from the log body.
   *
   * @param endPosition The end position of the current chunk.
   * @return String The decoded log chunk.
   */
  String retrieveChunk(Integer endPosition) {
    return EncodingUtil.base64Decode(
        EncodingUtil.base64Encode(logBody).substring(startPosition, endPosition)
      )
      .toString();
  }

  /**
   * Extracts the value associated with a specified key from a given text.
   * The method uses a regular expression to find the key and capture its corresponding value.
   *
   * @param text The text to search for the key-value pair.
   * @param key The key whose associated value is to be extracted.
   * @return String The value associated with the specified key, or null if the key is not found.
   */
  static String extractValue(String text, String key) {
    Pattern p = Pattern.compile(key + ':\\s*(.+)');
    Matcher m = p.matcher(text);
    if (m.find()) {
      return m.group(1).trim();
    }
    return null;
  }

  /**
   * Sends a failure notification based on the provided error message.
   * The notification will be sent to either Salesforce or Slack, depending on
   * whether the Slack team ID is available.
   *
   * @param errorMessage The error message detailing the failure encountered during processing.
   */
  void sendFailureNotification(String errorMessage) {
    if (slackTeamId == null) {
      WhatIDoNotificationHandler.sendFailureNotificationToSalesforce(
        logId,
        fileName,
        analysisId,
        errorMessage
      );
    } else {
      WhatIDoNotificationHandler.sendFailureNotificationToSlack(
        logId,
        analysisId,
        errorMessage
      );
    }
  }
}