<script setup>
import { ref, computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import ChatbotDatabaseCredentialsAPI from 'dashboard/api/chatbotDatabaseCredentials';
import { SSL_MODES } from '../helpers/dbQuery';
import { FIELD_CLASS, LABEL_CLASS, HELP_CLASS } from '../helpers/styles';

import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Button from 'dashboard/components-next/button/Button.vue';

const emit = defineEmits(['saved']);
const { t } = useI18n();

const dialogRef = ref(null);
const credentialId = ref(null);
const form = ref({});
const isSaving = ref(false);
const isTesting = ref(false);
const testResult = ref(null);

const canSave = computed(
  () =>
    ['name', 'host', 'port', 'database', 'username'].every(key =>
      String(form.value[key] || '').trim()
    ) &&
    (credentialId.value || form.value.password)
);

const open = credential => {
  credentialId.value = credential?.id || null;
  testResult.value = null;
  form.value = {
    name: credential?.name || '',
    host: credential?.host || '',
    port: credential?.port || 5432,
    database: credential?.database || '',
    username: credential?.username || '',
    password: '',
    ssl_mode: credential?.ssl_mode || 'prefer',
  };
  dialogRef.value.open();
};

const persist = async () => {
  const payload = { chatbot_database_credential: form.value };
  if (credentialId.value) {
    await ChatbotDatabaseCredentialsAPI.update(credentialId.value, payload);
  } else {
    const { data } = await ChatbotDatabaseCredentialsAPI.create(payload);
    credentialId.value = data.id;
  }
  emit('saved');
};

const save = async () => {
  isSaving.value = true;
  try {
    await persist();
    dialogRef.value.close();
  } catch (error) {
    useAlert(error.response?.data?.message || t('CHATBOTS.API.ERROR'));
  } finally {
    isSaving.value = false;
  }
};

// The password stays on the server, so the connection is saved first and tested there.
const test = async () => {
  isTesting.value = true;
  testResult.value = null;
  try {
    await persist();
    await ChatbotDatabaseCredentialsAPI.test(credentialId.value);
    testResult.value = { ok: true };
  } catch (error) {
    testResult.value = {
      ok: false,
      message: error.response?.data?.message || t('CHATBOTS.API.ERROR'),
    };
  } finally {
    isTesting.value = false;
  }
};

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="2xl"
    type="edit"
    :title="t('CHATBOTS.DATABASE.EDIT_TITLE')"
    :description="t('CHATBOTS.DATABASE.EDIT_DESCRIPTION')"
    :confirm-button-label="t('CHATBOTS.DATABASE.SAVE')"
    :is-loading="isSaving"
    :disable-confirm-button="!canSave"
    @confirm="save"
  >
    <div class="grid grid-cols-1 gap-4 sm:grid-cols-6">
      <label class="flex flex-col gap-1.5 sm:col-span-6">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.NAME') }}</span>
        <input
          v-model="form.name"
          :class="FIELD_CLASS"
          :placeholder="t('CHATBOTS.DATABASE.NAME_PLACEHOLDER')"
        />
      </label>
      <label class="flex flex-col gap-1.5 sm:col-span-4">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.HOST') }}</span>
        <input
          v-model="form.host"
          :class="FIELD_CLASS"
          :placeholder="t('CHATBOTS.DATABASE.HOST_PLACEHOLDER')"
        />
      </label>
      <label class="flex flex-col gap-1.5 sm:col-span-2">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.PORT') }}</span>
        <input
          v-model.number="form.port"
          type="number"
          class="reset-base"
          :class="FIELD_CLASS"
        />
      </label>
      <label class="flex flex-col gap-1.5 sm:col-span-6">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.DATABASE') }}</span>
        <input v-model="form.database" :class="FIELD_CLASS" />
      </label>
      <label class="flex flex-col gap-1.5 sm:col-span-3">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.USERNAME') }}</span>
        <input
          v-model="form.username"
          autocomplete="off"
          :class="FIELD_CLASS"
        />
      </label>
      <label class="flex flex-col gap-1.5 sm:col-span-3">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.PASSWORD') }}</span>
        <input
          v-model="form.password"
          type="password"
          autocomplete="new-password"
          class="reset-base"
          :class="FIELD_CLASS"
          :placeholder="
            credentialId ? t('CHATBOTS.DATABASE.PASSWORD_KEEP') : ''
          "
        />
      </label>
      <label class="flex flex-col gap-1.5 sm:col-span-6">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.DATABASE.SSL_MODE') }}</span>
        <select v-model="form.ssl_mode" :class="FIELD_CLASS">
          <option v-for="mode in SSL_MODES" :key="mode" :value="mode">
            {{
              t('CHATBOTS.DATABASE.SSL_OPTION', {
                mode,
                help: t(
                  `CHATBOTS.DATABASE.SSL.${mode.replace('-', '_').toUpperCase()}`
                ),
              })
            }}
          </option>
        </select>
      </label>
      <div class="flex flex-col gap-2 sm:col-span-6">
        <div class="flex flex-wrap items-center gap-3">
          <Button
            type="button"
            size="sm"
            variant="faded"
            color="slate"
            icon="i-lucide-plug"
            :is-loading="isTesting"
            :disabled="!canSave"
            :label="t('CHATBOTS.DATABASE.TEST')"
            @click="test"
          />
          <span
            v-if="testResult?.ok"
            class="flex items-center gap-1.5 text-sm text-n-teal-11"
          >
            <span class="i-lucide-circle-check size-4" />
            {{ t('CHATBOTS.DATABASE.TEST_OK') }}
          </span>
        </div>
        <p
          v-if="testResult && !testResult.ok"
          class="flex items-start gap-2 p-3 mb-0 text-xs rounded-lg bg-n-ruby-2 text-n-ruby-11"
        >
          <span class="i-lucide-circle-x size-4 shrink-0" />
          {{ testResult.message }}
        </p>
        <p class="mb-0" :class="HELP_CLASS">
          {{ t('CHATBOTS.DATABASE.SECURITY_HELP') }}
        </p>
      </div>
    </div>
  </Dialog>
</template>
