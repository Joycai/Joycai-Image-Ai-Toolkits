/// Pure Dart port types and compatibility rules for the Workflow Canvas DAG.
///
/// `video` and `audio` are reserved for Phase 2 so saved workflows and the
/// validator share a single forward-compatible vocabulary.
enum WorkflowPortType { image, imageList, text, video, audio }

enum WorkflowPortDirection { input, output }

enum WorkflowNodeType {
  imageInput,
  textInput,
  promptMerge,
  imageMux,
  llmPrompt,
  imageGenerate,
  imageProcess,
  outputPreview,
}

/// Separator presets for [WorkflowNodeType.promptMerge].
enum WorkflowPromptMergeSeparator { doubleNewline, newline, comma, space, custom }

/// Supported high-level AI image processing operations for [WorkflowNodeType.imageProcess].
enum WorkflowImageProcessOperation {
  cutout,
  upscale,
  segment,
  layers;

  static const defaultSize = '2K';
  List<String> get sizes =>
      this == WorkflowImageProcessOperation.upscale ? const ['2K', '4K', '8K'] : const ['1K', '2K'];
  String resolveSize(String? requested) => sizes.contains(requested) ? requested! : defaultSize;
}

class WorkflowPortSpec {
  const WorkflowPortSpec({
    required this.id,
    required this.type,
    required this.direction,
    this.required = false,
    this.multiInput = false,
  });

  final String id;
  final WorkflowPortType type;
  final WorkflowPortDirection direction;
  final bool required;
  final bool multiInput;
}

/// Returns true when an output port of [source] may connect to an input port
/// of [target].
bool isWorkflowPortCompatible(WorkflowPortType source, WorkflowPortType target) {
  if (source == target) return true;
  if (source == WorkflowPortType.image && target == WorkflowPortType.imageList) return true;
  return false;
}

const Map<WorkflowNodeType, List<WorkflowPortSpec>> _nodeInputSpecs = {
  WorkflowNodeType.imageInput: <WorkflowPortSpec>[],
  WorkflowNodeType.textInput: <WorkflowPortSpec>[],
  WorkflowNodeType.promptMerge: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'promptA',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.input,
      required: false,
    ),
    WorkflowPortSpec(
      id: 'promptB',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.input,
      required: false,
    ),
  ],
  WorkflowNodeType.imageMux: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'images',
      type: WorkflowPortType.imageList,
      direction: WorkflowPortDirection.input,
      required: true,
      multiInput: true,
    ),
  ],
  WorkflowNodeType.llmPrompt: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'images',
      type: WorkflowPortType.imageList,
      direction: WorkflowPortDirection.input,
      required: false,
      multiInput: true,
    ),
    WorkflowPortSpec(
      id: 'instruction',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.input,
      required: true,
    ),
  ],
  WorkflowNodeType.imageGenerate: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'references',
      type: WorkflowPortType.imageList,
      direction: WorkflowPortDirection.input,
      required: false,
      multiInput: true,
    ),
    WorkflowPortSpec(
      id: 'prompt',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.input,
      required: true,
    ),
  ],
  WorkflowNodeType.imageProcess: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'image',
      type: WorkflowPortType.image,
      direction: WorkflowPortDirection.input,
      required: true,
    ),
    WorkflowPortSpec(
      id: 'instruction',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.input,
      required: false,
    ),
  ],
  WorkflowNodeType.outputPreview: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'images',
      type: WorkflowPortType.imageList,
      direction: WorkflowPortDirection.input,
      required: true,
      multiInput: true,
    ),
  ],
};

const Map<WorkflowNodeType, List<WorkflowPortSpec>> _nodeOutputSpecs = {
  WorkflowNodeType.imageInput: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'output',
      type: WorkflowPortType.image,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.textInput: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'output',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.promptMerge: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'prompt',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.imageMux: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'images',
      type: WorkflowPortType.imageList,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.llmPrompt: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'prompt',
      type: WorkflowPortType.text,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.imageGenerate: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'image',
      type: WorkflowPortType.image,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.imageProcess: <WorkflowPortSpec>[
    WorkflowPortSpec(
      id: 'image',
      type: WorkflowPortType.image,
      direction: WorkflowPortDirection.output,
    ),
    WorkflowPortSpec(
      id: 'images',
      type: WorkflowPortType.imageList,
      direction: WorkflowPortDirection.output,
    ),
  ],
  WorkflowNodeType.outputPreview: <WorkflowPortSpec>[],
};

List<WorkflowPortSpec> workflowInputPortsOf(WorkflowNodeType type) =>
    _nodeInputSpecs[type] ?? const <WorkflowPortSpec>[];

List<WorkflowPortSpec> workflowOutputPortsOf(WorkflowNodeType type) =>
    _nodeOutputSpecs[type] ?? const <WorkflowPortSpec>[];

WorkflowPortSpec? workflowPortById(
  WorkflowNodeType type,
  String portId,
  WorkflowPortDirection direction,
) {
  final list = direction == WorkflowPortDirection.input
      ? workflowInputPortsOf(type)
      : workflowOutputPortsOf(type);
  for (final spec in list) {
    if (spec.id == portId) return spec;
  }
  return null;
}
