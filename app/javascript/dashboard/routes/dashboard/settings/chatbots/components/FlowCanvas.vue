<script setup>
import { ref, computed, watch, nextTick } from 'vue';
import { useI18n } from 'vue-i18n';
import { useResizeObserver } from '@vueuse/core';
import { BLOCK_TYPES, blockEdges, layoutColumns } from '../helpers/blocks';

const props = defineProps({
  graph: { type: Object, required: true },
  selectedId: { type: String, default: '' },
  problems: { type: Object, default: () => ({}) },
});
const emit = defineEmits(['select']);

const { t } = useI18n();
const boardRef = ref(null);
const lines = ref([]);
const boardSize = ref({ width: 0, height: 0 });

const layout = computed(() => layoutColumns(props.graph));
const columnOf = computed(() => {
  const map = {};
  layout.value.columns.forEach((ids, index) =>
    ids.forEach(id => {
      map[id] = index;
    })
  );
  return map;
});

const isForward = (from, to) =>
  columnOf.value[to] !== undefined && columnOf.value[to] > columnOf.value[from];

// Connections that go back to an earlier block are listed inside the card instead of drawn,
// otherwise every "Voltar ao início" would cross the whole board.
const returnTargets = id => {
  const targets = blockEdges(props.graph.nodes[id])
    .map(edge => edge.target)
    .filter(target => props.graph.nodes[target] && !isForward(id, target));
  return [...new Set(targets)];
};

const forwardTargets = id => {
  const targets = blockEdges(props.graph.nodes[id])
    .map(edge => edge.target)
    .filter(target => isForward(id, target));
  return [...new Set(targets)];
};

const snippet = block => block.text || block.url || '';

const drawLines = () => {
  const board = boardRef.value;
  if (!board) return;
  const origin = board.getBoundingClientRect();
  const rectOf = id =>
    board.querySelector(`[data-block-id="${id}"]`)?.getBoundingClientRect();
  const result = [];
  Object.entries(props.graph.nodes).forEach(([id, block]) => {
    const targets = new Set(
      blockEdges(block)
        .map(edge => edge.target)
        .filter(target => isForward(id, target))
    );
    targets.forEach(target => {
      const from = rectOf(id);
      const to = rectOf(target);
      if (!from || !to) return;
      const x1 = from.right - origin.left;
      const y1 = from.top + from.height / 2 - origin.top;
      const x2 = to.left - origin.left;
      const y2 = to.top + to.height / 2 - origin.top;
      const bend = Math.max(32, (x2 - x1) / 2);
      result.push({
        key: `${id}>${target}`,
        active: [id, target].includes(props.selectedId),
        d: `M ${x1} ${y1} C ${x1 + bend} ${y1}, ${x2 - bend} ${y2}, ${x2} ${y2}`,
      });
    });
  });
  lines.value = result;
  boardSize.value = { width: board.scrollWidth, height: board.scrollHeight };
};

watch(
  () => [props.graph, props.selectedId],
  () => nextTick(drawLines),
  { deep: true, immediate: true }
);
useResizeObserver(boardRef, drawLines);
</script>

<template>
  <div class="w-full h-full overflow-auto bg-n-surface-2">
    <div
      ref="boardRef"
      class="relative flex flex-col gap-6 p-4 md:inline-flex md:flex-row md:items-start md:gap-16 md:p-6 md:min-w-full"
    >
      <svg
        class="absolute top-0 left-0 hidden pointer-events-none md:block"
        :width="boardSize.width"
        :height="boardSize.height"
      >
        <path
          v-for="line in lines"
          :key="line.key"
          :d="line.d"
          fill="none"
          stroke-width="2"
          :class="line.active ? 'stroke-n-brand' : 'stroke-n-slate-6'"
        />
      </svg>

      <div
        v-for="(ids, columnIndex) in [...layout.columns, layout.loose]"
        :key="columnIndex"
        class="relative flex flex-col w-full gap-3 md:gap-4 md:w-64 shrink-0"
        :class="{ hidden: !ids.length }"
      >
        <p
          v-if="columnIndex < layout.columns.length"
          class="flex items-center gap-1.5 mb-0 text-xs font-medium tracking-wide uppercase text-n-slate-10"
        >
          <span
            class="flex items-center justify-center rounded-full size-5 bg-n-alpha-2 text-n-slate-12"
          >
            {{ columnIndex + 1 }}
          </span>
          {{ t('CHATBOTS.EDITOR.STEP', { n: columnIndex + 1 }) }}
        </p>
        <p
          v-else
          class="flex items-center gap-1.5 mb-0 text-xs font-medium text-n-amber-11"
        >
          <span class="i-lucide-unlink size-3.5" />
          {{ t('CHATBOTS.EDITOR.LOOSE_BLOCKS') }}
        </p>
        <button
          v-for="id in ids"
          :key="id"
          type="button"
          :data-block-id="id"
          class="flex flex-col gap-2 p-3 text-start rounded-xl border bg-n-solid-1 shadow-sm"
          :class="
            id === selectedId
              ? 'border-n-brand outline outline-2 outline-n-brand'
              : 'border-n-weak hover:border-n-slate-7'
          "
          @click="emit('select', id)"
        >
          <span class="flex items-center justify-between gap-2">
            <span
              class="flex items-center gap-1.5 px-1.5 py-0.5 text-xs font-medium rounded-md"
              :class="BLOCK_TYPES[graph.nodes[id].type].tone"
            >
              <span
                class="size-3.5"
                :class="BLOCK_TYPES[graph.nodes[id].type].icon"
              />
              {{
                t(`CHATBOTS.BLOCKS.${graph.nodes[id].type.toUpperCase()}.NAME`)
              }}
            </span>
            <span
              v-if="id === graph.start"
              class="px-1.5 py-0.5 text-xs font-medium rounded-md bg-n-brand text-white"
            >
              {{ t('CHATBOTS.EDITOR.START') }}
            </span>
            <span
              v-else-if="problems[id]"
              class="i-lucide-triangle-alert size-4 text-n-amber-11"
            />
          </span>
          <span class="text-sm font-medium text-n-slate-12">
            {{ graph.nodes[id].label }}
          </span>
          <span
            v-if="snippet(graph.nodes[id])"
            class="text-xs whitespace-pre-line text-n-slate-11 line-clamp-2"
          >
            {{ snippet(graph.nodes[id]) }}
          </span>
          <span
            v-if="graph.nodes[id].type === 'menu'"
            class="flex flex-col gap-1"
          >
            <span
              v-for="(option, index) in graph.nodes[id].options"
              :key="index"
              class="flex items-center gap-1.5 px-2 py-1 text-xs rounded-md bg-n-alpha-2 text-n-slate-12"
            >
              <span class="font-medium text-n-slate-11">{{ index + 1 }}</span>
              <span class="truncate">{{ option.label }}</span>
            </span>
          </span>
          <span
            v-if="forwardTargets(id).length"
            class="flex flex-wrap gap-1 md:hidden"
          >
            <span
              v-for="target in forwardTargets(id)"
              :key="target"
              class="flex items-center gap-1 px-1.5 py-0.5 text-xs rounded-md bg-n-blue-3 text-n-blue-11"
            >
              <span class="i-lucide-arrow-down size-3" />
              {{ graph.nodes[target].label }}
            </span>
          </span>
          <span v-if="returnTargets(id).length" class="flex flex-wrap gap-1">
            <span
              v-for="target in returnTargets(id)"
              :key="target"
              class="flex items-center gap-1 px-1.5 py-0.5 text-xs rounded-md bg-n-slate-3 text-n-slate-11"
            >
              <span class="i-lucide-corner-up-left size-3" />
              {{ graph.nodes[target].label }}
            </span>
          </span>
        </button>
      </div>
    </div>
  </div>
</template>
