/**
 * WhatIDoSlackAnalysisSendifier is a utility class responsible for sending analysis results to Slack.
 * It formats the analysis information into a structured message and posts it to a specified Slack channel.
 * This class leverages the Slack API to facilitate communication and provides an interface for sending
 * detailed analysis results, including links to the corresponding analysis records in Salesforce.
 *
 * @see WhatIDoLogChunkProcessor
 */
public with sharing class WhatIDoSlackAnalysisSendifier {
  /**
   * Sends the analysis result to Slack using the provided user ID.
   * This method constructs a message with the analysis and sends it to a specified Slack channel.
   *
   * @param logId The ID of the log being analyzed.
   * @param fileName The name of the file associated with the log.
   * @param numberOfChunks Total number of chunks processed.
   * @param chunkNumber The current chunk number being processed.
   * @param slackUserId The Slack user ID to whom the message will be sent.
   * @param slackTeamId The Slack team ID for the associated team.
   * @param analysis The analysis result to send to Slack.
   * @param analysisId The ID of the analysis record related to the log.
   * @throws Exception if there is an error during the HTTP callout to Slack.
   * @see WhatIDoLogChunkProcessor
   * @return void
   * @example
   * {@code
   * WhatIDoSlackAnalysisSendifier.sendAnalysisToSlack(logId, fileName, numberOfChunks, chunkNumber, slackUserId, slackTeamId, analysis, analysisId);
   * }
   */
  @future(callout=true)
  public static void sendAnalysisToSlack(
    Id logId,
    String fileName,
    Integer numberOfChunks,
    Integer chunkNumber,
    String slackUserId,
    String slackTeamId,
    String analysis,
    Id analysisId
  ) {
    List<Map<String, Object>> blocks = new List<Map<String, Object>>();

    String header;
    if (logId != null) {
      header = String.format(
        Label.Slack_Log_Analysis_Header,
        new List<Object>{ logId }
      );
    } else if (fileName != null) {
      header = String.format(
        Label.Slack_File_Analysis_Header,
        new List<Object>{ fileName }
      );
    }

    blocks.add(
      new Map<String, Object>{
        'type' => 'header',
        'text' => new Map<String, String>{
          'type' => 'plain_text',
          'text' => header
        }
      }
    );

    if (numberOfChunks > 1) {
      blocks.add(
        new Map<String, Object>{
          'type' => 'section',
          'text' => new Map<String, String>{
            'type' => 'mrkdwn',
            'text' => chunkNumber +
            '/' +
            numberOfChunks
          }
        }
      );

      blocks.add(new Map<String, Object>{ 'type' => 'divider' });
    }

    blocks.add(
      new Map<String, Object>{
        'type' => 'section',
        'text' => new Map<String, String>{
          'type' => 'mrkdwn',
          'text' => analysis
        }
      }
    );

    if (chunkNumber == numberOfChunks) {
      blocks.add(
        new Map<String, Object>{
          'type' => 'actions',
          'elements' => new List<Map<String, Object>>{
            new Map<String, Object>{
              'type' => 'button',
              'text' => new Map<String, String>{
                'type' => 'plain_text',
                'text' => Label.Button_Slack_Go_To_Analysis
              },
              'style' => 'primary',
              'url' => Url.getOrgDomainUrl() +
              '/lightning/r/Analysis__c/' +
              analysisId +
              '/view',
              'action_id' => 'go_to_record_button'
            }
          }
        }
      );
    } else {
      blocks.add(new Map<String, Object>{ 'type' => 'divider' });
    }

    WhatIDoUtils.sendBlocksToSlack(slackUserId, slackTeamId, blocks);
  }
}