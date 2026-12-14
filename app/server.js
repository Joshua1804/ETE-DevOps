'use strict';
const { createApp } = require('./app');
const port = process.env.PORT || 3000;
createApp().listen(port, () => console.log(`Cats vs Dogs listening on ${port}`));
