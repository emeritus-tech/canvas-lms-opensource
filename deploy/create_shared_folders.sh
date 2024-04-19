# bin/sh

for folder in brandable_css_brands \
  js-utils/lib \
  js-utils/node_modules \
  js-utils/es \
  node_modules \
  reports \
  yarn-cache \
  files \
  k5uploader/es \
  k5uploader/lib \
  k5uploader/node_modules \
  old-copy-of-react-14-yarn.lock/node_modules \
  styleguide \
  canvas-media/es \
  canvas-media/lib \
  canvas-media/node_modules \
  locales \
  pacts \
  translations \
  canvas-planner/node_modules \
  canvas-planner/lib \
  jest-moxios-utils/node_modules \
  log \
  public/dist \
  yardoc
  do
    mkdir -p ./data/$folder
done

chown -R $USER ./data
