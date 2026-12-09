import { frontendURL } from '../../../../helper/URLHelper';
import SettingsWrapper from '../SettingsWrapper.vue';
import Index from './Index.vue';
import Editor from './Editor.vue';

export default {
  routes: [
    {
      path: frontendURL('accounts/:accountId/settings/chatbots'),
      meta: { permissions: ['administrator'] },
      component: SettingsWrapper,
      props: { keepAlive: false },
      children: [
        {
          path: '',
          name: 'chatbots_list',
          component: Index,
          meta: { permissions: ['administrator'] },
        },
      ],
    },
    {
      path: frontendURL('accounts/:accountId/settings/chatbots/:chatbotId'),
      name: 'chatbots_edit',
      component: Editor,
      meta: { permissions: ['administrator'] },
    },
  ],
};
