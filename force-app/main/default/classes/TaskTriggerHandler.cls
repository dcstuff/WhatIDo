public with sharing class TaskTriggerHandler {
  public static void onAfterInsert(List<Task> tasks) {
    for (Task t : tasks) {
      if (t.Type != 'What I Do') {
        continue;
      }
      sendTaskToSlack(t.Id, t.OwnerId, t.Subject, t.Description);
    }
  }

  @future(callout=true)
  static void sendTaskToSlack(
    Id taskId,
    Id ownerId,
    String errorType,
    String errorSource
  ) {
    String slackUserId = WhatIDoUtils.getSlackUserId(ownerId);
    String slackTeamId = WhatIDoUtils.retrieveSlackTeamId();

    List<Map<String, Object>> blocks = new List<Map<String, Object>>();

    blocks.add(
      new Map<String, Object>{
        'type' => 'header',
        'text' => new Map<String, String>{
          'type' => 'plain_text',
          'text' => Label.Slack_Task_Header
        }
      }
    );

    blocks.add(
      new Map<String, Object>{
        'type' => 'section',
        'text' => new Map<String, String>{
          'type' => 'mrkdwn',
          'text' => '*' +
          Label.Slack_Task_Error_Type +
          ':* ' +
          errorType
        }
      }
    );

    blocks.add(
      new Map<String, Object>{
        'type' => 'section',
        'text' => new Map<String, String>{
          'type' => 'mrkdwn',
          'text' => '*' +
          Label.Slack_Task_Error_Source +
          ':* ' +
          errorSource
        }
      }
    );

    blocks.add(
      new Map<String, Object>{
        'type' => 'actions',
        'elements' => new List<Map<String, Object>>{
          new Map<String, Object>{
            'type' => 'button',
            'text' => new Map<String, String>{
              'type' => 'plain_text',
              'text' => Label.Button_Slack_Go_To_Task
            },
            'style' => 'primary',
            'url' => Url.getOrgDomainUrl() +
            '/lightning/r/Task/' +
            taskId +
            '/view',
            'action_id' => 'go_to_record_button'
          }
        }
      }
    );

    blocks.add(
      new Map<String, Object>{
        'type' => 'section',
        'text' => new Map<String, String>{
          'type' => 'mrkdwn',
          'text' => Label.Slack_Task_PS
        }
      }
    );

    WhatIDoUtils.sendBlocksToSlack(slackUserId, slackTeamId, blocks);
  }
}