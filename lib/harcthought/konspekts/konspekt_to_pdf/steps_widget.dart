import 'package:flutter/material.dart' show TimeOfDay;
import 'package:harcapp_core/harcthought/konspekts/common.dart' as konspekt_common;
import 'package:harcapp_core/harcthought/konspekts/konspekt.dart';
import 'package:harcapp_core/harcthought/konspekts/konspekt_to_pdf/step_widget.dart';
import 'package:html_pdf_widgets/html_pdf_widgets.dart';

import 'common.dart';

Future<List<Widget>> StepsWidget(
    Konspekt konspekt,
    List<TimeOfDay>? stepsTimeTable,
    Font font,
    Font fontHalfBold,
    Font fontBold,
    Font fontItalic,
    Font fontHalfBoldItalic,
    Font fontBoldItalic,
    { bool groupsOnSeparatePages = false }
    ) async {

  List<KonspektStep> steps = konspekt.allSteps;

  if(steps.isEmpty)
    return [];

  List<Widget> stepWidgets = [

    SizedBox(height: elementBigSeparator),

    HeaderWidget('Plan', fontBold),

    SizedBox(height: elementSmallSeparator),

  ];

  if(konspekt.stepGroups == null)
    for(int i=0; i<steps.length; i++) {
      stepWidgets.addAll(
          await StepWidget(
              konspekt,
              steps[i],
              stepsTimeTable?[i],
              i,
              null,
              font,
              fontHalfBold,
              fontBold,
              fontItalic,
              fontHalfBoldItalic,
              fontBoldItalic
          )
      );
      if(i<steps.length - 1)
        stepWidgets.add(SizedBox(height: 1.5*elementBigSeparator));
    }
  else {
    int globalStepIdx = 0;
    for (int groupIdx=0; groupIdx<konspekt.stepGroups!.length; groupIdx++) {
      KonspektStepGroup group = konspekt.stepGroups![groupIdx];

      final bool pageBreakBefore = groupsOnSeparatePages && groupIdx > 0;
      if(pageBreakBefore)
        stepWidgets.add(NewPage());

      // Build time table for this group, similar to UI widget
      TimeOfDay? groupStartTime = stepsTimeTable == null ? null : stepsTimeTable[globalStepIdx];
      List<TimeOfDay>? groupStepsTimeTable = groupStartTime == null ? null : konspekt_common.buildTimeTable(group.steps, groupStartTime);

      for(int stepIdx=0; stepIdx<group.steps.length; stepIdx++) {
        stepWidgets.addAll(
            await StepWidget(
                konspekt,
                group.steps[stepIdx],
                groupStepsTimeTable?[stepIdx],
                stepIdx,
                groupIdx,
                font,
                fontHalfBold,
                fontBold,
                fontItalic,
                fontHalfBoldItalic,
                fontBoldItalic
            )
        );
        final bool isLastInGroup = stepIdx == group.steps.length - 1;
        final bool nextGroupOnNewPage = isLastInGroup && groupsOnSeparatePages;
        if(globalStepIdx < steps.length - 1 && !nextGroupOnNewPage)
          stepWidgets.add(SizedBox(height: 1.5 * elementBigSeparator));
        globalStepIdx++;
      }
    }
  }

  return stepWidgets;

}
