
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:init-fn 'app.client/main!) (:reload-fn 'app.client/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :http $ {} (:init-fn 'app.wasi.http/handle-request) (:mode :native) (:reload-fn 'app.wasi.http/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
    :server $ {} (:init-fn 'app.server/main!) (:reload-fn 'app.server/reload!) (:target :native)
      :modules $ []
    :web $ {} (:init-fn 'app.wasi.web/main!) (:mode :js) (:reload-fn 'app.wasi.web/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.wasi.web-types/WebOp
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*preview-data $ %{} 'CodeEntry
          :code $ quote $ defref *preview-data ([])
          :schema $ quote $ Ref
            List $ Map Tag schema/DataValue
        '*states $ %{} 'CodeEntry
          :code $ quote $ defref *states ({})
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store (app.schema/ViewState :initial)
          :schema $ quote $ Ref schema/ViewState
        '*store-twig $ %{} 'CodeEntry
          :code $ quote $ defref *store-twig None
          :schema $ quote $ Ref (Option recollect.edn-diff/TwigVal)
        'FetchResponse $ %{} 'CodeEntry
          :code $ quote $ deftrait FetchResponse
            .text $ Fn app.client/FetchResponse $ -> JsObject
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'connect! $ %{} 'CodeEntry
          :code $ quote $ defn connect! ()
            let
                parse-url $ js-cast url-parse $ Fn String Bool (-> JsObject) (:features :js-ffi)
                url-obj $ parse-url (contract/expect-string "|location href" js/location.href) true
                query $ contract/object-field "|connection URL" url-obj |query
                raw-host $ contract/object-field "|connection query" query |host
                raw-port $ contract/object-field "|connection query" query |port
                host $ if (js-present? raw-host) (contract/expect-string "|connection host" raw-host) (contract/expect-string "|location hostname" js/location.hostname)
                port $ if (js-present? raw-port) (contract/expect-string "|connection port" raw-port)
                  str $ :port config/site
              let
                  on-open $ fn (event) (simulate-login!) &unit
                  on-close $ fn (event) (reset! *store-twig None)
                    reset! *store $ app.schema/ViewState :offline
                    render-app!
                    js/console.error "|Lost connection!"
                    , &unit
                  on-data $ fn (raw)
                    on-server-data $ schema/decode-server-event raw
                    , &unit
                ws-edn.client/ws-connect-typed!
                  if config/dev? (str |ws:// host |: port) |wss://cp.topix.im/ws
                  ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                  ws-edn.client/ClientCallbacks :on-open (Some on-open) :on-close (Some on-close) :on-error None :on-data $ Some on-data
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            match op
              (app.schema/LocalOp action)
                match action
                  (:states cursor s)
                    do
                      reset! *states $ update-states @*states cursor s
                      render-app!
                  (:effect/connect) (connect!)
              (app.schema/RemoteOp action)
                ws-send! $ schema/remote-op-to-wire-frame action
              (app.schema/ServiceOp action)
                ws-send! $ schema/service-op-to-wire-frame action
            , &unit
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'load-preview-data! $ %{} 'CodeEntry
          :code $ quote $ defn load-preview-data! ()
            match
              try-js $ let
                  response $ js-cast
                    calcit.js/js-await $ js/fetch $ if config/dev? |http://localhost:11030/ |/apis/query
                    , 'app.client/FetchResponse
                  text $ decode-map-as
                    calcit.js/js-await $ .text response
                    , String
                  parsed $ match (edn:parse text)
                    (:ok edn) (schema/edn->tag-map edn)
                    (:err _) ({})
                  empty-snippets $ []
                  snippets $ .unwrap-or (get parsed :snippets-list) empty-snippets
                reset! *preview-data $ match
                  try-decode-map-as snippets $ List $ Map Tag app.schema/DataValue
                  (:ok xs) xs
                  (:err _) ([])
                render-app!
                , &unit
              (:ok _) &unit
              (:err error)
                do (js/console.warn |Failed-to-load-preview-data error)
                  reset! *preview-data $ []
                  render-app!
                  , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state) (:async) (:open :decode)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            load-preview-data!
            if config/dev? $ calcit.js/load-console-formatter!
            render-app!
            connect!
            on-page-touch $ fn ()
              when
                = @*store $ app.schema/ViewState :offline
                connect!
              , &unit
            visibility-heartbeat
              fn () $ match @*store
                (:ready _)
                  dispatch! $ app.schema/ServiceOp :effect/ping
                _ &unit
              , 3000
            println "|App started!"
            js/setTimeout read-from-clipboard! 500
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ def mount-target
            narrow-element $ .unwrap $ query-selector |.app
          :schema $ quote respo.dom/DomElement
        'on-server-data $ %{} 'CodeEntry
          :code $ quote $ defn on-server-data (event)
            match event
              (:patch changes)
                do
                  when config/dev? $ js/console.log |Changes changes
                  let
                      base $ match @*store-twig
                        (:some t) t
                        (:none) (recollect.edn-diff/TwigVal :nil)
                    match (try-patch-twig-val base changes)
                      (:ok next-twig)
                        do
                          reset! *store-twig $ Some next-twig
                          reset! *store $ app.schema/ViewState :ready $ schema/twig-val->tag-map next-twig
                          render-app!
                      (:err err)
                        js/console.error "|Patch failed:" $ twig-patch-error-message err
              (:effect/pong) &unit
            , &unit
          :schema $ quote $ Fn schema/ServerEvent (-> Unit) (:features :io :js-ffi :state)
        'read-from-clipboard! $ %{} 'CodeEntry
          :code $ quote $ defn read-from-clipboard! ()
            match
              calcit.js/js-await $ clipboard-read-text!
              (:ok text)
                respo.controller.client/send-to-component! $ any:box $ app.schema/ClipboardEvent :clipboard/read text
              (:err error) (js/console.warn |Clipboard-read-skipped error)
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state) (:async)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              if
                or
                  .some? $ js-nullish->option client-errors
                  .some? $ js-nullish->option server-errors
                show-hud! |error $ str client-errors &newline server-errors
                do (show-hud! |inactive |) (clear-cache!) (render-app!) (println "|Code updated.") (show-hud! |ok~ |Ok)
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            render-with! mount-target
              fn () $ comp-container
                .unwrap-or (get @*states :states)
                  assert-type ({}) respo.schema/StateValue
                , @*store @*preview-data
              , dispatch!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'simulate-login! $ %{} 'CodeEntry
          :code $ quote $ defn simulate-login! ()
            match
              storage-get $ decode-map-as (:storage-key config/site) 'String
              (:some raw)
                do (println "|Found storage.")
                  match (edn:parse raw)
                    (:ok edn)
                      dispatch! $ app.schema/RemoteOp :user/log-in $ schema/decode-credentials (schema/edn->data-value edn) false
                    (:err _) &unit
              (:none) (println "|Found no storage.")
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.client $ :require
          respo.core :refer $ render-with! clear-cache! realize-ssr!
          respo.cursor :refer $ update-states
          app.comp.container :refer $ comp-container
          app.schema :as schema
          app.config :as config
          ws-edn.client :refer $ ws-connect! ws-send!
          cumulo-util.core :refer $ on-page-touch visibility-heartbeat
          |url-parse :default url-parse
          |bottom-tip :default hud!
          |./calcit.build-errors :default client-errors
          |../js-out/calcit.build-errors :default server-errors
          js-ffi.browser :refer $ query-selector storage-get clipboard-read-text!
          respo.ffi.browser :refer $ narrow-element
          js-ffi.contract :as contract
          recollect.edn-diff :refer $ try-patch-twig-val twig-patch-error-message
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'comp-container $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-container (states store preview-data)
            match store
              (:ready store)
                let
                    session $ decode-map-as
                      .unwrap-or (get store :session) ({})
                      Map Tag app.schema/DataValue
                    router $ decode-map-as
                      .unwrap-or (get store :router) ({})
                      Map Tag app.schema/DataValue
                    user $ decode-map-as
                      .unwrap-or (get store :user) ({})
                      Map Tag app.schema/DataValue
                    logged-in? $ decode-map-as
                      .unwrap-or (get store :logged-in?) false
                      , 'Bool
                    count-members $ decode-map-as
                      .unwrap-or (get store :count) 0
                      , 'Number
                    snippets $ decode-map-as
                      .unwrap-or (get store :snippets) ([])
                      List $ Map Tag app.schema/DataValue
                    show-all? $ decode-map-as
                      .unwrap-or (get store :show-all?) false
                      , 'Bool
                    color $ decode-map-as
                      .unwrap-or (get store :color) |white
                      , 'String
                    reel-length $ decode-map-as
                      .unwrap-or (get store :reel-length) 0
                      , 'Number
                  div
                    {} $ :class-name $ str-spaced css/global css/fullscreen css/column
                    comp-navigation (>> states :nav) user logged-in? count-members false
                    div
                      {} $ :class-name $ str-spaced css/expand css/column
                      if logged-in?
                        match
                          match
                            try-decode-map-as
                              .unwrap-or (get router :name) :unknown
                              quote Tag
                            (:ok tag) tag
                            (:err _) :unknown
                          :home $ assert-type
                            comp-home (>> states :snippets) snippets show-all? $ Some user
                            , respo.schema/ChildNode
                          :profile $ assert-type
                            comp-profile user $ decode-map-as
                              .unwrap-or (get router :data) ({})
                              Map Number String
                            , respo.schema/ChildNode
                          _ $ assert-type
                            <> $ str router
                            , respo.schema/ChildNode
                        assert-type
                          div ({})
                            Some $ comp-preview (>> states :preview) preview-data :login
                            comp-login $ >> states :login
                          , respo.schema/ChildNode
                      comp-status-color color
                      if dev?
                        Some $ comp-inspect |Store store $ {} (:bottom 40) (:left 0) (:max-width |100%)
                        , None
                      comp-messages
                        decode-map-as
                          .unwrap-or (get session :messages) ({})
                          Map String app.schema/DataValue
                        {}
                        fn (info d!)
                          fn-type $ Fn (Map Tag respo-message.schema/MessageField)
                            Fn app.schema/UiOp $ -> Unit
                            -> Unit
                          d! $ app.schema/RemoteOp :session/remove-message $ decode-map-as
                            .unwrap $ get info :id
                            , String
                          , &unit
                      if dev?
                        Some $ comp-reel reel-length $ {} (:bottom 40)
                        , None
              (:initial)
                comp-preview (>> states :preview) preview-data :connecting
              (:offline)
                comp-preview (>> states :preview) preview-data :connecting
          :schema $ quote $ Fn respo.schema/StateValue app.schema/ViewState
            List $ Map Tag app.schema/DataValue
            -> respo.schema/Component
            :features :io :state
        'comp-preview $ %{} 'CodeEntry
          :code $ quote $ defn comp-preview (states preview-data stage)
            div ({})
              div $ {} $ :style
                {}
                  :height $ if (= stage :login) 144 176
                  :margin-bottom 8
                  :background-color $ hsl 0 0 90
                  :margin-top 24
              comp-home states preview-data true None
          :schema $ quote $ Fn respo.schema/States
            List $ Map Tag app.schema/DataValue
            , Tag (-> respo.schema/Element) (:features :io :state)
        'comp-status-color $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} (:class-name style-status-buble)
              :style $ {} $ :background-color color
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'style-body $ %{} 'CodeEntry
          :code $ quote $ def style-body
            {} $ :padding "|8px 16px"
          :schema $ quote $ Map Tag String
        'style-status-buble $ %{} 'CodeEntry
          :code $ quote $ defstyle style-status-buble
            {} $ |& $ {} (:width 16) (:height 16) (:position :absolute) (:bottom 10) (:left 10) (:border-radius |8px) (:opacity 0.8)
          :schema $ quote String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.container $ :require
          respo.util.format :refer $ hsl
          respo-ui.core :as ui
          respo-ui.css :as css
          respo.core :refer $ defcomp <> div span >> button
          respo.comp.inspect :refer $ comp-inspect
          respo.comp.space :refer $ =<
          app.comp.navigation :refer $ comp-navigation
          app.comp.profile :refer $ comp-profile
          app.comp.login :refer $ comp-login
          respo-message.comp.messages :refer $ comp-messages
          cumulo-reel.comp.reel :refer $ comp-reel
          app.config :refer $ dev?
          app.comp.home :refer $ comp-home
          app.config :as config
          respo.css :refer $ defstyle
    'app.comp.copied $ %{} 'FileEntry
      :defs $ {} $ 'comp-copied
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-copied (states value child)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:none)
                    {} $ :visible? false
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag Bool
                      (:ok m) m
                      (:err _)
                        {} $ :visible? false
                copy-text! $ js-cast copy! $ Fn String (-> Unit) (:features :js-ffi)
              div
                {}
                  :style $ merge ui/flex $ {} (:position :relative) (:cursor :pointer) (:max-width |100%)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :js-ffi :state
                    copy-text! value
                    d! $ app.schema/LocalOp :states cursor $ {} (:visible? true)
                    js/setTimeout
                      fn ()
                        d! $ app.schema/LocalOp :states cursor $ {} (:visible? false)
                        , &unit
                      , 1200
                    , &unit
                , child $ if
                  .unwrap-or (get state :visible?) false
                  Some $ div
                    {} $ :style $ {} (:position :absolute) (:top 8) (:left 8) (:background-color :black) (:color :white) (:padding "|0 8px") (:font-size 12)
                    <> |Copied
                  , None
          :schema $ quote $ Fn respo.schema/States String respo.schema/Element (-> respo.schema/Component) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.copied $ :require
          hsl.core :refer $ hsl
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> >> <> div button textarea span
          respo.comp.space :refer $ =<
          |copy-text-to-clipboard :default copy!
    'app.comp.home $ %{} 'FileEntry
      :defs $ {}
        'AnchorElement $ %{} 'CodeEntry
          :code $ quote $ deftrait AnchorElement (:href 'String) (:download 'String)
            .set-attribute! $ Fn AnchorElement String String $ -> Unit
            .click! $ Fn AnchorElement $ -> Unit
            .remove! $ Fn AnchorElement $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:click! |click) (:remove! |remove) (:set-attribute! |setAttribute)
          :schema $ quote Trait
        'BlobHost $ %{} 'CodeEntry
          :code $ quote $ deftrait BlobHost (:type 'String)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'ClipboardData $ %{} 'CodeEntry
          :code $ quote $ deftrait ClipboardData (:files 'app.comp.upload/FileList)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'ClipboardEvent $ %{} 'CodeEntry
          :code $ quote $ deftrait ClipboardEvent (:clipboardData 'app.comp.home/ClipboardData)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'DataTransferHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DataTransferHost (:items 'app.comp.home/DataTransferItemListHost)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'DataTransferItemHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DataTransferItemHost
            .get-as-file $ Fn app.comp.home/DataTransferItemHost $ -> (JsNullish app.comp.upload/FileItem)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :get-as-file |getAsFile
          :schema $ quote Trait
        'DataTransferItemListHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DataTransferItemListHost (:length 'Number)
            .item $ Fn app.comp.home/DataTransferItemListHost Number $ -> (JsNullish app.comp.home/DataTransferItemHost)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'DragEventHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DragEventHost (:data-transfer 'app.comp.home/DataTransferHost)
            .prevent-default! $ Fn app.comp.home/DragEventHost $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:data-transfer |dataTransfer) (:prevent-default! |preventDefault)
          :schema $ quote Trait
        'FetchResponse $ %{} 'CodeEntry
          :code $ quote $ deftrait FetchResponse
            .blob $ Fn app.comp.home/FetchResponse $ -> JsObject
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'as-snippets $ %{} 'CodeEntry
          :code $ quote $ defn as-snippets (value)
            decode-map-as value $ List $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ List $ Map Tag schema/DataValue
            :generics Input
        'comp-box $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-box (states user)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:none)
                    {} $ :content |
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag String
                      (:ok m) m
                      (:err _)
                        {} $ :content |
                content $ .unwrap-or (get state :content) |
                send! $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/UiOp $ -> Unit
                    -> Unit
                    :features :js-ffi
                  when
                    not $ .blank? content
                    d! $ app.schema/RemoteOp :snippet/create $ decode-map-as content 'String
                    d! $ app.schema/LocalOp :states cursor $ assoc state :content |
                  , &unit
                confirm-plugin $ use-confirm-with (>> states :clipboard-confirm)
                  {} $ :text "|Clipboard content detected, would you like to fill it into the input box?"
                  fn (cursor state) (app.schema/LocalOp :states cursor state)
                props $ {} (:value content)
                  :style $ {} (:min-height 120) (:font-family ui/font-code) (:overflow :auto) (:width |100%) (:white-space :pre) (:resize :vertical)
                  :autofocus true
                  :placeholder "|Command Enter to send..."
                  :class-name $ str-spaced css/flex css/textarea schema/box-name
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/LocalOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    d! $ app.schema/LocalOp :states cursor $ assoc state :content (respo.core/event-value e)
                    , &unit
                  :on-keydown $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    when
                      and
                        = 13 $ .unwrap-or
                          js-nullish->option $ :keycode e
                          , -1
                        not $ .unwrap-or
                          js-nullish->option $ :shift? e
                          , false
                      .prevent-default! $ js-cast (:event e) 'app.comp.home/DragEventHost
                      send! e d!
                    , &unit
                  :on-paste $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/RemoteOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    let
                        event $ js-cast (:event e) 'app.comp.home/ClipboardEvent
                        clipboard-data $ js-cast (.-clipboardData event) 'app.comp.home/ClipboardData
                        files $ .-files clipboard-data
                      let
                          file $ .item files 0
                        when (js-present? file)
                          upload-file! file user d! $ fn (_e) &unit
                    , &unit
              []
                respo.schema/RespoListener :name :clipboard-listener :handler $ fn (event d!)
                  fn-type $ Fn Any
                    Fn schema/UiOp (-> Unit) (:features :io :state)
                    -> Unit
                    :features :io :state
                  match (any:downcast event app.schema/ClipboardEvent)
                    (:some clipboard)
                      match clipboard $
                        :clipboard/read text
                        when
                          not $ .blank? text
                          .show-with-text confirm-plugin d!
                            str "|Clipboard content detected, would you like to fill it into the input box?\n" text
                            fn () $ d! $ app.schema/RemoteOp :snippet/create text
                    (:none) &unit
                  , &unit
                div ({}) (textarea props) (respo.comp.space/space-y 8)
                  div
                    {} $ :class-name css/row-parted
                    div
                      {} $ :class-name css/row-middle
                      a
                        {} (:style style/link)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/LocalOp $ -> Unit
                              -> Unit
                              :features :js-ffi
                            d! $ app.schema/LocalOp :states cursor $ assoc state :content |
                            , &unit
                        <> |Clear
                    div
                      {} $ :style $ {}
                      a
                        {} (:style style/link)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/LocalOp $ -> Unit
                              -> Unit
                              :features :js-ffi
                              :async
                            match
                              calcit.js/js-await $ clipboard-read-text!
                              (:ok text)
                                d! $ app.schema/LocalOp :states cursor $ assoc state :content text
                              (:err error) (js/console.warn |Clipboard-read-skipped error)
                            , &unit
                        <> |Read
                      respo.comp.space/space-x 8
                      button
                        {} (:style style/button)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/UiOp $ -> Unit
                              -> Unit
                              :features :js-ffi
                            send! e d!
                            , &unit
                        <> |Send
                  .render confirm-plugin
          :schema $ quote $ Fn respo.schema/States (Map Tag schema/DataValue) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-home $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-home (states snippets show-all? user)
            div
              {}
                :class-name $ str-spaced css/column css/expand
                :style $ {} (:padding "|12px 16px 240px 16px") (:overflow :auto)
                  :background-color $ hsl 0 0 97
                :on-dragover $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/RemoteOp $ -> Unit
                    -> Unit
                    :features :js-ffi
                  let
                      event $ js-cast (:event e) 'app.comp.home/DragEventHost
                    .prevent-default! event
                  , &unit
                :on-drop $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/RemoteOp $ -> Unit
                    -> Unit
                    :features :js-ffi
                  let
                      event $ js-cast (:event e) 'app.comp.home/DragEventHost
                      data-transfer $ js-cast (.-data-transfer event) 'app.comp.home/DataTransferHost
                      items $ js-cast (.-items data-transfer) 'app.comp.home/DataTransferItemListHost
                    .prevent-default! event
                    each
                      range $ .-length items
                      fn (idx)
                        let
                            item? $ .item items idx
                          when (js-present? item?)
                            let
                                file? $ .get-as-file item?
                              when (js-present? file?)
                                match user
                                  (:none) &unit
                                  (:some info)
                                    upload-file! file? info d! $ fn (_e) &unit
                  , &unit
              match user
                (:none) None
                (:some info)
                  Some $ div
                    {} $ :style $ {} (:position :relative)
                    comp-box (>> states :box) info
              respo.comp.space/space-y 8
              list->
                {}
                  :class-name $ str-spaced style-grid-list
                  :style $ {} $ :width |100%
                -> (as-snippets snippets) reverse $ .map $ fn (snippet)
                  let
                      k $ decode-map-as
                        .unwrap-or (get snippet :id) |
                        , 'respo.schema/CoordKey
                    [] k $ comp-snippet (>> states k) k snippet
              if (not show-all?)
                Some $ div
                  {} $ :class-name css/center
                  span $ {} (:class-name style-all-tag) (:inner-text "|Show all")
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/RemoteOp :session/show-all
                      , &unit
                , None
          :schema $ quote $ Fn respo.schema/States
            List $ Map Tag schema/DataValue
            , Bool
              Option $ Map Tag schema/DataValue
              -> respo.schema/Component
              :features :io :js-ffi :state
        'comp-snippet $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-snippet (states k snippet)
            let
                content $ decode-map-as
                  .unwrap-or (get snippet :content) |
                  , 'String
                remove-plugin $ use-confirm-with (>> states :remove)
                  {} $ :text "|Sure to remove?"
                  fn (cursor state) (app.schema/LocalOp :states cursor state)
                some-img $ if
                  match
                    try-decode-map-as
                      .unwrap-or (get snippet :type) :text
                      , 'Tag
                    (:ok t) (= t :file)
                    (:err _) false
                  match
                    try-decode-map-as
                      .unwrap-or (get snippet :url) |
                      , 'String
                    (:ok url)
                      if (img-url? url) (Some url) None
                    (:err _) None
                  , None
              div
                {}
                  :class-name $ str-spaced css/row style-snippet
                  :style $ match some-img
                    (:some url)
                      {} $ :background-image $ str "|url(" url |?imageView2/q/50/2/w/320/h/320 "|)"
                    (:none) ({})
                comp-copied (>> states :copied) content $ pre
                  {} $ :class-name $ str-spaced css/flex style-snippet-content
                  span $ {} (:class-name style-snippet-span) (:inner-text content)
                match some-img
                  (:some url)
                    Some $ a
                      {}
                        :class-name $ str-spaced css/center style-link-mark
                        :style $ {} $ :right 104
                        :on-click $ fn (e d!) (download-image! url) &unit
                      comp-i :download 14 $ hsl 200 80 60
                  (:none) None
                match some-img
                  (:some url)
                    Some $ a
                      {}
                        :class-name $ str-spaced css/center style-link-mark
                        :style $ {} $ :right 72
                        :on-click $ fn (e d!) (copy-to-clipboard url) &unit
                      comp-i :copy 14 $ hsl 200 80 60
                  (:none) None
                if (starts-with? content |http)
                  Some $ a
                    {}
                      :class-name $ str-spaced css/center style-link-mark
                      :style $ {} $ :right 40
                      :on-click $ fn (e d!) (js/window.open content) &unit
                    comp-i :external-link 14 $ hsl 200 80 60
                  , None
                div
                  {}
                    :class-name $ str-spaced css/center style-link-mark style-remove
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      .show remove-plugin d! $ fn () $ d!
                        app.schema/RemoteOp :snippet/remove-one $ decode-map-as
                          .unwrap-or (get snippet :id) |
                          , 'String
                      , &unit
                  comp-i :trash-2 14 $ hsl 0 80 50
                .render remove-plugin
          :schema $ quote $ Fn respo.schema/States respo.schema/CoordKey (Map Tag schema/DataValue) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'copy-to-clipboard $ %{} 'CodeEntry
          :code $ quote $ defn copy-to-clipboard (url) (fn-type Async)
            let
                res $ js-cast
                  calcit.js/js-await $ js/fetch url
                  , 'app.comp.home/FetchResponse
                blob $ js-cast
                  calcit.js/js-await $ .blob res
                  , 'app.comp.home/BlobHost
                blob-type $ .-type blob
              calcit.js/js-await $ js/navigator.clipboard.write $ calcit.js/js-array
                calcit.js/new js/ClipboardItem $ js/Object.fromEntries $ calcit.js/js-array (calcit.js/js-array blob-type blob)
              println "|copied blob"
          :schema $ quote $ Fn String (-> Unit) (:features :io :js-ffi) (:async)
        'download-image! $ %{} 'CodeEntry
          :code $ quote $ defn download-image! (url) (fn-type Async)
            let
                url $ decode-map-as url 'String
                res $ js-cast
                  calcit.js/js-await $ js/fetch url
                  , 'app.comp.home/FetchResponse
                blob $ calcit.js/js-await $ .blob res
                object-url $ js/URL.createObjectURL blob
                a-el $ js-cast (js/document.createElement |a) 'app.comp.home/AnchorElement
                name $ .unwrap-or
                  last $ split url |/
                  , |download
              calcit.js/set! (.-href a-el) object-url
              calcit.js/set! (.-download a-el) name
              .set-attribute! a-el |download name
              js/console.log name a-el url
              js/document.body.appendChild a-el
              .click! a-el
              .remove! a-el
            , &unit
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi) (:async)
        'img-url? $ %{} 'CodeEntry
          :code $ quote $ defn img-url? (url)
            or (ends-with? url |.png) (ends-with? url |.jpg) (ends-with? url |.jpeg) (ends-with? url |.webp)
          :schema $ quote $ Fn String (-> Bool)
        'style-all-tag $ %{} 'CodeEntry
          :code $ quote $ defstyle style-all-tag
            {} $ |& $ {} (:width 120) (:background-color :white) (:font-family ui/font-fancy) (:text-align :center)
              :border $ str "|1px solid " $ hsl 0 0 90
              :cursor :pointer
          :schema $ quote String
        'style-grid-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-grid-list
            {} $ |& $ {} (:display :grid) (:grid-template-columns "|repeat(auto-fit, minmax(360px, 1fr))") (:gap 12)
          :schema $ quote String
        'style-link-mark $ %{} 'CodeEntry
          :code $ quote $ defstyle style-link-mark
            {}
              |& $ {} (:position :absolute) (:bottom 8) (:width 28) (:height 28) (:cursor :pointer) (:border-radius |20px) (:transition-duration |230ms) (:line-height 1)
                :background-color $ hsl 0 0 100 $ Some 0.9
                :opacity 0.2
                :box-shadow $ str "|1px 1px 4px " $ hsl 0 0 0 (Some 0.3)
              |&:hover $ {} $ :transform "|scale(1.1)"
              (str |. style-snippet "|:hover &")
                {} $ :opacity 1
              "|& i" $ {} (:transition-duration |300ms) (:transform "|scale(1)")
              "|&:active i" $ {} (:transition-duration |0ms) (:transform "|scale(1.2)")
          :schema $ quote String
        'style-remove $ %{} 'CodeEntry
          :code $ quote $ defstyle style-remove
            {} $ |& $ {} (:right 8)
          :schema $ quote String
        'style-snippet $ %{} 'CodeEntry
          :code $ quote $ defstyle style-snippet
            {}
              |& $ {} (:margin-bottom 8) (:max-width |100%) (:position :relative) (:background-repeat :no-repeat) (:background-size :contain) (:min-height |160px) (:border-radius |6px) (:background-position :center)
                :background-color $ hsl 0 0 100
                :border $ str "|1px solid " $ hsl 0 0 84
                :transition-duration |240ms
              |&:hover $ {}
                :box-shadow $ str "|1px 1px 6px " $ hsl 0 0 0 (Some 0.4)
                :background-size :cover
          :schema $ quote String
        'style-snippet-content $ %{} 'CodeEntry
          :code $ quote $ defstyle style-snippet-content
            {} $ |& $ {} (:font-family ui/font-code) (:min-height 80) (:margin 0) (:white-space :pre-wrap) (:word-break :break-all) (:padding 16) (:max-height |50vh) (:max-width |100%) (:overflow :auto) (:line-height |21px) (:height |100%)
          :schema $ quote String
        'style-snippet-span $ %{} 'CodeEntry
          :code $ quote $ defstyle style-snippet-span
            {}
              |& $ {} (:opacity 0.5) (:transition-duration |240ms)
              (str |. style-snippet "|:hover &")
                {} (:opacity 1)
                  :background-color $ hsl 0 0 100 $ Some 0.9
          :schema $ quote String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.home $ :require
          respo-ui.core :refer $ hsl
          respo-ui.css :as css
          respo.css :refer $ defstyle
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> >> button <> span textarea pre div a input
          respo.comp.space :refer $ =<
          app.comp.copied :refer $ comp-copied
          app.style :as style
          feather.core :refer $ comp-i
          app.comp.upload :refer $ upload-file!
          js-ffi.browser :refer $ clipboard-read-text!
          respo-alerts.core :refer $ use-confirm-with
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:none) initial-state
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag String
                      (:ok m) m
                      (:err _) initial-state
              div
                {}
                  :class-name $ str-spaced css/flex css/center
                  :style $ {} $ :padding |80px
                div ({})
                  div
                    {} $ :style $ {}
                    div ({})
                      input $ {} (:placeholder |Username)
                        :value $ .unwrap-or (get state :username) |
                        :class-name css/input
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :js-ffi :state
                          d! $ app.schema/LocalOp :states cursor $ assoc state :username (respo.core/event-value e)
                          , &unit
                    respo.comp.space/space-y 8
                    div ({})
                      input $ {} (:placeholder |Password)
                        :value $ .unwrap-or (get state :password) |
                        :class-name css/input
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :js-ffi :state
                          d! $ app.schema/LocalOp :states cursor $ assoc state :password (respo.core/event-value e)
                          , &unit
                  respo.comp.space/space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up") (:class-name css/link)
                      :on-click $ on-submit
                        .unwrap-or (get state :username) |
                        .unwrap-or (get state :password) |
                        , true
                    respo.comp.space/space-x 8
                    span $ {} (:inner-text "|Log in") (:class-name css/link)
                      :on-click $ on-submit
                        .unwrap-or (get state :username) |
                        .unwrap-or (get state :password) |
                        , false
          :schema $ quote $ Fn respo.schema/States (-> respo.schema/Component)
        'initial-state $ %{} 'CodeEntry
          :code $ quote $ def initial-state
            {} (:username |) (:password |)
          :schema $ quote $ Map Tag String
        'on-submit $ %{} 'CodeEntry
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              dispatch! $ if signup?
                app.schema/RemoteOp :user/sign-up $ app.schema/Credentials :username username :password password
                app.schema/RemoteOp :user/log-in $ app.schema/Credentials :username username :password password
              storage-set!
                decode-map-as (:storage-key config/site) 'String
                format-cirru-edn $ [] username password
              , &unit
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn schema/RemoteOp $ -> Unit
              -> Unit
              :features :js-ffi
            :features :js-ffi
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.login $ :require
          respo.core :refer $ defcomp <> div input button span
          respo.comp.space :refer $ =<
          respo.comp.inspect :refer $ comp-inspect
          respo-ui.core :as ui
          app.schema :as schema
          app.style :as style
          app.config :as config
          respo.css :refer $ defstyle
          respo-ui.css :as css
          js-ffi.browser :refer $ storage-set!
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {}
        'comp-navigation $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-navigation (states user logged-in? count-members offline?)
            div
              {}
                :class-name $ str-spaced css/row-parted style-nav
                :style $ if offline?
                  {} $ :opacity 0.1
                  {}
              div
                {} (:class-name css/row-middle)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :home
                      Map Tag app.schema/DataValue
                    , &unit
                  :style $ {} $ :cursor :pointer
                <> |Copyboard
                respo.comp.space/space-x 12
                comp-file-upload (>> states :upload) user
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :profile
                      Map Tag app.schema/DataValue
                    , &unit
                <> $ if logged-in? |Me |Guest
                respo.comp.space/space-x 8
                <> $ str count-members
          :schema $ quote $ Fn respo.schema/States (Map Tag app.schema/DataValue) Bool Number Bool (-> respo.schema/Component)
        'style-nav $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav
            {} $ |& $ {} (:justify-content :space-between) (:padding "|0px 16px") (:font-size 16) (:font-family ui/font-fancy)
              :background-color $ :theme config/site
              :color :white
              :z-index 100
          :schema $ quote String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.navigation $ :require
          hsl.core :refer $ hsl
          respo-ui.core :as ui
          respo-ui.css :as css
          respo.comp.space :refer $ =<
          respo.core :refer $ defcomp >> <> span div
          app.config :as config
          app.comp.upload :refer $ comp-file-upload
          respo.css :refer $ defstyle
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {} $ 'comp-profile
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} $ :style $ merge ui/flex
                {} $ :padding 16
              div
                {} $ :style $ {} (:font-family ui/font-fancy) (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ match
                  try-decode-map-as
                    .unwrap-or (get user :name) |
                    quote String
                  (:ok n) n
                  (:err _) |
              respo.comp.space/space-y 16
              div
                {} $ :style ui/row
                <> |Members:
                respo.comp.space/space-x 8
                list->
                  {} $ :style ui/row
                  map-list-kv members $ fn (k username)
                    [] k $ div
                      {} $ :style $ {} (:padding "|0 8px")
                        :border $ str "|1px solid " $ hsl 0 0 80
                        :border-radius |16px
                        :margin "|0 4px"
                      <> username
              respo.comp.space/space-y 48
              div ({})
                a
                  {}
                    :style $ {} (:font-size 14) (:cursor :pointer)
                      :background-color $ hsl 200 80 80
                      :color :white
                      :padding "|0 8px"
                    :on-click $ fn (e dispatch!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn app.schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      dispatch! $ app.schema/RemoteOp :user/log-out
                      storage-remove! $ decode-map-as (:storage-key config/site) 'String
                      , &unit
                  <> "|Log out"
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Number String) (-> respo.schema/Component) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.profile $ :require
          respo-ui.core :refer $ hsl
          app.config :as config
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> <> span div a
          respo.comp.space :refer $ =<
          js-ffi.browser :refer $ storage-remove!
    'app.comp.upload $ %{} 'FileEntry
      :defs $ {}
        'AxiosClient $ %{} 'CodeEntry
          :code $ quote $ deftrait AxiosClient
            :post $ Fn String String Dynamic $ -> Dynamic
            :put $ Fn String Dynamic Dynamic $ -> Dynamic
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'AxiosResponse $ %{} 'CodeEntry
          :code $ quote $ deftrait AxiosResponse (:data 'String)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'FileItem $ %{} 'CodeEntry
          :code $ quote $ deftrait FileItem (:name 'String) (:size 'Number)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'FileList $ %{} 'CodeEntry
          :code $ quote $ deftrait FileList (:length 'Number)
            .item $ Fn app.comp.upload/FileList Number $ -> (JsNullish app.comp.upload/FileItem)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'InputElement $ %{} 'CodeEntry
          :code $ quote $ deftrait InputElement (:files 'app.comp.upload/FileList) (:value 'String)
            .click $ Fn app.comp.upload/InputElement $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'InputEvent $ %{} 'CodeEntry
          :code $ quote $ deftrait InputEvent (:target 'app.comp.upload/InputElement)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'MimeClient $ %{} 'CodeEntry
          :code $ quote $ deftrait MimeClient
            :getType $ Fn String $ -> String
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'UploadProgressEvent $ %{} 'CodeEntry
          :code $ quote $ deftrait UploadProgressEvent (:loaded Number)
            :total $ JsNullish Number
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-file-upload $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-file-upload (states user)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                progress $ match (get states :data)
                  (:none) None
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag $ Option Number
                      (:ok m)
                        .unwrap-or (get m :uploading) None
                      (:err _) None
                uploading? $ .some? progress
                up $ .unwrap-or progress 0
              div
                {} $ :class-name css/row-middle
                input $ {} (:type |file) (:id |upload-input) (:class-name style-hidden-input) (:multiple true)
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    let
                        event $ js-cast (:event e) 'app.comp.upload/InputEvent
                        target $ js-cast (.-target event) 'app.comp.upload/InputElement
                        files $ js-cast (.-files target) 'app.comp.upload/FileList
                      each
                        range $ .-length files
                        fn (idx)
                          let
                              file $ .item files idx
                            when (js-present? file)
                              let
                                  typed-file $ js-cast file 'app.comp.upload/FileItem
                                if
                                  < (.-size typed-file) 100000000
                                  upload-file! typed-file user d! $ fn (next)
                                    d! $ app.schema/LocalOp :states cursor $ assert-type
                                      {} $ :uploading next
                                      , respo.schema/StateValue
                                    , &unit
                                  js/console.warn "|File too large"
                            , &unit
                      calcit.js/set! (.-value target) |
                    , &unit
                a
                  {} (:class-name css/link)
                    :style $ {} $ :color (hsl 200 90 70)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp $ -> Unit
                        -> Unit
                        :features :js-ffi
                      .click $ js-cast (js/document.querySelector |#upload-input) 'app.comp.upload/InputElement
                      , &unit
                  <> |Upload
                if uploading?
                  span
                    {} (:class-name css/font-fancy)
                      :style $ {} (:margin-left 8) (:font-size 12) (:font-style :italic)
                        :color $ hsl 0 0 60
                    <> $ str "|uploading: "
                      .round $ * 100 up
                      , |%
                  span $ {}
          :schema $ quote $ Fn respo.schema/States (Map Tag schema/DataValue) (-> respo.schema/Component) (:features :js-ffi)
        'decorate-name $ %{} 'CodeEntry
          :doc "|`paste` event uses default name `image.png` as the file name, need to overwrite that.\n\nalso spaces in filekey causes problems of inline CSS, need to replace that."
          :code $ quote $ defn decorate-name (img-name)
            if (= |image.png img-name)
              str |pasted-
                :iso $ date-now-snapshot
                , |.png
              &str:replace
                &str:replace (&str:replace img-name "| " |-) "|)" |_bo_
                , "|(" |_bc_
          :schema $ quote $ Fn String (-> String)
        'style-hidden-input $ %{} 'CodeEntry
          :code $ quote $ defstyle style-hidden-input
            {} $ |& $ {} (:display :none)
          :schema $ quote String
        'upload-file! $ %{} 'CodeEntry
          :code $ quote $ defn upload-file! (file user d! mutate!)
            let
                client $ js-cast upload-client 'app.comp.upload/AxiosClient
                calc-md5 $ js-cast load_md5 $ Fn FileItem (-> JsObject) (:features :js-ffi)
                digest $ calcit.js/js-await $ calc-md5 file
                file-key $ str digest |/ $ decorate-name (.-name file)
                res $ js-cast
                  calcit.js/js-await $ .!post client |https://cp.topix.im/token
                    format-cirru-edn $ {}
                      :user $ .unwrap-or (get user :name) |
                      :pass $ .unwrap-or (get user :token) |
                      :file-key file-key
                    js-object $ :onUploadProgress $ fn (event)
                      fn-type $ Fn UploadProgressEvent (-> Unit) (:features :js-ffi)
                      let
                          progress-event $ js-cast event 'app.comp.upload/UploadProgressEvent
                          loaded $ .-loaded progress-event
                          raw-total $ .-total progress-event
                        when (js-present? raw-total)
                          let
                              total $ decode-map-as raw-total 'Number
                            when (> total 0)
                              mutate! $ Some $ / loaded total
                      , &unit
                  , 'app.comp.upload/AxiosResponse
                presigned-url $ match
                  edn:parse $ decode-map-as (.-data res) 'String
                  (:ok edn)
                    match
                      try-decode-map-as
                        .unwrap-or
                          get (schema/edn->tag-map edn) :url
                          , |
                        , 'String
                      (:ok url) url
                      (:err _) |
                  (:err _) |
                ret $ calcit.js/js-await $ .!put client presigned-url file
                  js-object $ :headers $ js-object
                    |Content-Type $ .!getType (js-cast mime 'app.comp.upload/MimeClient) file-key
              js/console.log "|Upload result:" ret
              d! $ app.schema/RemoteOp :snippet/create-file
                decode-map-as (str |https://cos-sh.tiye.me/cos-up/ file-key) 'String
                decode-map-as :file 'Tag
              mutate! None
            , &unit
          :schema $ quote $ Fn FileItem (Map Tag schema/DataValue)
            Fn schema/RemoteOp $ -> Unit
            Fn (Option Number) (-> Unit) (:features :js-ffi)
            -> Unit
            :features :js-ffi
            :async
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.upload $ :require
          respo-ui.core :refer $ hsl
          respo-ui.css :as css
          respo.css :refer $ defstyle
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> >> button <> span textarea pre div a input
          respo.comp.space :refer $ =<
          app.comp.copied :refer $ comp-copied
          app.style :as style
          respo-alerts.core :refer $ use-confirm
          feather.core :refer $ comp-i
          |mime :default mime
          js-ffi.shared :refer $ date-now-snapshot
          |../lib/upload-client.mjs :default upload-client
          |../lib/md5.mjs :refer $ load_md5
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'SiteConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct SiteConfig (:port Number) (:http-port Number) (:title String) (:icon String) (:theme String) (:storage-key String) (:storage-file String)
          :schema $ quote StructDef
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            let
                mode $ .unwrap-or (get-env |mode) |release
              = mode |dev
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            SiteConfig :port 11006 :http-port 11030 :title |Copyboard :icon |http://cdn.tiye.me/logo/copyboard.png :theme |#ECCE32 :storage-key |copyboard :storage-file |storage.cirru
          :schema $ quote SiteConfig
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClipboardEvent $ %{} 'CodeEntry
          :doc "|Local Copyboard event delivered through the shared Respo listener bus."
          :code $ quote $ defenum ClipboardEvent (:clipboard/read String)
          :schema $ quote EnumDef
        'ConfigValue $ %{} 'CodeEntry
          :code $ quote $ defunion ConfigValue String Number
          :schema $ quote UnionDef
        'ConnectionOp $ %{} 'CodeEntry
          :code $ quote $ defenum ConnectionOp (:session/connect) (:session/disconnect)
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :schema $ quote StructDef
        'DataValue $ %{} 'CodeEntry
          :code $ quote $ defunion DataValue Bool Number String Tag (Option app.schema/DataValue) (List app.schema/DataValue) (Map app.schema/DataValue app.schema/DataValue)
          :schema $ quote UnionDef
        'LocalOp $ %{} 'CodeEntry
          :code $ quote $ defenum LocalOp
            :states (List respo.schema/CoordKey) respo.schema/StateValue
            :effect/connect
          :schema $ quote EnumDef
        'RecordOp $ %{} 'CodeEntry
          :code $ quote $ defunion RecordOp app.schema/RemoteOp app.schema/ConnectionOp
          :schema $ quote UnionDef
        'RemoteOp $ %{} 'CodeEntry
          :code $ quote $ defenum RemoteOp (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out) (:session/remove-message String)
            :router/change $ Map Tag app.schema/DataValue
            :snippet/create String
            :snippet/create-file String Tag
            :snippet/remove-one String
            :session/show-all
          :schema $ quote EnumDef
        'RemoteWireOp $ %{} 'CodeEntry
          :code $ quote $ defenum RemoteWireOp
            :user/log-in $ List String
            :user/sign-up $ List String
            :user/log-out
            :session/remove-message $ Map Tag String
            :router/change $ Map Tag app.schema/DataValue
            :snippet/create String
            :snippet/create-file String Tag
            :snippet/remove-one String
            :session/show-all
          :schema $ quote EnumDef
        'ServerEvent $ %{} 'CodeEntry
          :code $ quote $ defenum ServerEvent (:effect/pong)
            :patch $ List recollect.edn-diff/TwigChange
          :schema $ quote EnumDef
        'ServerOp $ %{} 'CodeEntry
          :code $ quote $ defunion ServerOp app.schema/RemoteOp app.schema/ConnectionOp app.schema/ServiceOp
          :schema $ quote UnionDef
        'ServiceOp $ %{} 'CodeEntry
          :code $ quote $ defenum ServiceOp (:effect/persist) (:effect/ping) (:reel/reset) (:reel/merge)
          :schema $ quote EnumDef
        'UiOp $ %{} 'CodeEntry
          :code $ quote $ defunion UiOp app.schema/LocalOp app.schema/RemoteOp app.schema/ServiceOp
          :schema $ quote UnionDef
        'ViewState $ %{} 'CodeEntry
          :code $ quote $ defenum ViewState (:initial) (:offline)
            :ready $ Map Tag app.schema/DataValue
          :schema $ quote EnumDef
        'box-name $ %{} 'CodeEntry
          :code $ quote $ def box-name |submit-box
          :schema $ quote String
        'configs $ %{} 'CodeEntry
          :code $ quote $ def configs
            {} (:storage-key |workflow-storage) (:port 11006)
          :schema $ quote $ Map Tag ConfigValue
        'data-value->twig-key $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-key (k)
            match k
              (Tag t)
                recollect.edn-diff/TwigKey :tag $ to-string t
              (String s) (recollect.edn-diff/TwigKey :string s)
              (Number n) (recollect.edn-diff/TwigKey :number n)
              _ $ recollect.edn-diff/TwigKey :string $ format-cirru-edn k
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigKey)
        'data-value->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-val (v)
            match v
              (Bool b) (recollect.edn-diff/TwigVal :bool b)
              (Number n) (recollect.edn-diff/TwigVal :number n)
              (String s) (recollect.edn-diff/TwigVal :string s)
              (Tag t)
                recollect.edn-diff/TwigVal :tag $ to-string t
              (Option opt)
                match opt
                  (:none) (recollect.edn-diff/TwigVal :nil)
                  (:some inner) (data-value->twig-val inner)
              (List items)
                recollect.edn-diff/TwigVal :list $ map items data-value->twig-val
              (Map m)
                recollect.edn-diff/TwigVal :map $ map (.to-list m)
                  fn (pair)
                    fn-type $ Fn (Tuple DataValue DataValue) (-> recollect.edn-diff/TwigEntry)
                    recollect.edn-diff/TwigEntry :key
                      data-value->twig-key $ nth pair 0
                      , :val $ data-value->twig-val $ nth pair 1
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigVal)
        'database $ %{} 'CodeEntry
          :code $ quote $ def database
            {}
              :sessions $ {}
              :users $ {}
              :count 0
              :snippets $ []
          :schema $ quote $ Map Tag DataValue
        'decode-credentials $ %{} 'CodeEntry
          :code $ quote $ defn decode-credentials (raw signup?)
            let
                values $ decode-map-as raw $ List String
                fallback $ if signup? |unknown |
              Credentials :username
                .unwrap-or (.get values 0) fallback
                , :password $ .unwrap-or (.get values 1) fallback
          :schema $ quote $ Fn Input Bool (-> Credentials) (:generics Input)
        'decode-server-event $ %{} 'CodeEntry
          :code $ quote $ defn decode-server-event (raw)
            match raw
              (:list items)
                if
                  = 1 $ .len items
                  match
                    .unwrap $ .get items 0
                    (:tag kind)
                      if (= kind |effect/pong) (ServerEvent :effect/pong) (raise "|Invalid Copyboard server event")
                    _ $ raise "|Invalid Copyboard server event"
                  if
                    = 2 $ .len items
                    match
                      .unwrap $ .get items 0
                      (:tag kind)
                        if (= kind |patch)
                          match
                            .unwrap $ .get items 1
                            (:list raw-changes)
                              match (recollect.edn-diff/edn->twig-changes raw-changes)
                                (:ok changes) (ServerEvent :patch changes)
                                (:err detail)
                                  raise $ str "|Invalid Copyboard patch: " detail
                            _ $ raise "|Invalid Copyboard server event"
                          raise "|Invalid Copyboard server event"
                      _ $ raise "|Invalid Copyboard server event"
                    raise "|Invalid Copyboard server event"
              _ $ raise "|Invalid Copyboard server event"
          :schema $ quote $ Fn EdnValue (-> ServerEvent)
          :tests $ [] $ %{} 'TestEntry (:name |server-wire-restores-local-events)
            :code $ quote $ do
              assert= (ServerEvent :effect/pong)
                decode-server-event $ .unwrap $ edn:parse "|[] :effect/pong"
              let
                  expected $ recollect.edn-diff/TwigChange :replace $ recollect.edn-diff/TwigVal :map
                    [] $ recollect.edn-diff/TwigEntry :key (recollect.edn-diff/TwigKey :tag |logged-in?) :val $ recollect.edn-diff/TwigVal :bool false
                  wire $ .unwrap $ edn:parse
                    recollect.edn-diff/format-patch-frame $ [] expected
                assert=
                  ServerEvent :patch $ [] expected
                  decode-server-event wire
        'decode-server-op $ %{} 'CodeEntry
          :code $ quote $ defn decode-server-op (raw)
            match raw
              (:user/log-in op-data)
                Some $ app.schema/RemoteOp :user/log-in $ decode-credentials op-data false
              (:user/sign-up op-data)
                Some $ app.schema/RemoteOp :user/sign-up $ decode-credentials op-data true
              (:user/log-out op-data)
                Some $ app.schema/RemoteOp :user/log-out
              (:user/log-out)
                Some $ app.schema/RemoteOp :user/log-out
              (:session/remove-message op-data)
                match
                  try-decode-map-as op-data $ Map Tag app.schema/DataValue
                  (:ok m)
                    match (get m :id)
                      (:some id)
                        match (try-decode-map-as id 'String)
                          (:ok id-str)
                            Some $ app.schema/RemoteOp :session/remove-message id-str
                          (:err _) None
                      (:none) None
                  (:err _) None
              (:router/change op-data)
                Some $ app.schema/RemoteOp :router/change $ decode-map-as op-data (Map Tag app.schema/DataValue)
              (:snippet/create op-data)
                Some $ app.schema/RemoteOp :snippet/create $ decode-map-as op-data 'String
              (:snippet/create-file url kind)
                Some $ app.schema/RemoteOp :snippet/create-file (decode-map-as url 'String) (decode-map-as kind 'Tag)
              (:snippet/remove-one op-data)
                Some $ app.schema/RemoteOp :snippet/remove-one $ decode-map-as op-data 'String
              (:session/show-all op-data)
                Some $ app.schema/RemoteOp :session/show-all
              (:session/show-all)
                Some $ app.schema/RemoteOp :session/show-all
              (:effect/persist)
                Some $ app.schema/ServiceOp :effect/persist
              (:effect/ping)
                Some $ app.schema/ServiceOp :effect/ping
              (:reel/reset)
                Some $ app.schema/ServiceOp :reel/reset
              (:reel/merge)
                Some $ app.schema/ServiceOp :reel/merge
              (:session/connect)
                Some $ app.schema/ConnectionOp :session/connect
              (:session/disconnect)
                Some $ app.schema/ConnectionOp :session/disconnect
              _ None
          :schema $ quote $ Fn Input
            -> $ Option ServerOp
            :generics Input
            :open :decode
        'edn->data-value $ %{} 'CodeEntry
          :code $ quote $ defn edn->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:symbol s) s
              (:list items) (map items edn->data-value)
              (:set items)
                map (.to-list items) edn->data-value
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    assoc acc
                      edn->data-value $ nth pair 0
                      edn->data-value $ nth pair 1
          :schema $ quote $ Fn EdnValue (-> DataValue)
        'edn->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn edn->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    match (nth pair 0)
                      (:tag t)
                        assoc acc (to-tag t)
                          edn->data-value $ nth pair 1
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :schema $ quote $ Fn EdnValue
            -> $ Map Tag DataValue
        'normalize-wire-op-text $ %{} 'CodeEntry
          :code $ quote $ defn normalize-wire-op-text (raw)
            match (wss-wire/normalize-wire-op-text raw)
              (:ok normalized) normalized
              (:err _) |
          :schema $ quote $ Fn String (-> String)
        'notification $ %{} 'CodeEntry
          :code $ quote $ def notification
            {} (:id None) (:kind None) (:text None)
          :schema $ quote $ Map Tag (Option String)
        'parse-server-op $ %{} 'CodeEntry
          :code $ quote $ defn parse-server-op (raw)
            let
                normalized $ normalize-wire-op-text raw
              if (empty? normalized) None $ match (edn:parse normalized)
                (:err _) None
                (:ok value)
                  match value
                    (:list items)
                      if (empty? items) None $ let
                          head $ .unwrap $ .get items 0
                          len $ .len items
                          op-name $ match head
                            (:symbol s) (Some s)
                            (:tag s) (Some s)
                            _ None
                        match op-name
                          (:none) None
                          (:some name)
                            case name
                              |user/log-in $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:list creds)
                                    if
                                      = 2 $ .len creds
                                      match
                                        .unwrap $ .get creds 0
                                        (:string u)
                                          match
                                            .unwrap $ .get creds 1
                                            (:string p)
                                              Some $ app.schema/RemoteOp :user/log-in $ Credentials :username u :password p
                                            _ None
                                        _ None
                                      , None
                                  _ None
                                , None
                              |user/sign-up $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:list creds)
                                    if
                                      = 2 $ .len creds
                                      match
                                        .unwrap $ .get creds 0
                                        (:string u)
                                          match
                                            .unwrap $ .get creds 1
                                            (:string p)
                                              Some $ app.schema/RemoteOp :user/sign-up $ Credentials :username u :password p
                                            _ None
                                        _ None
                                      , None
                                  _ None
                                , None
                              |user/log-out $ Some $ app.schema/RemoteOp :user/log-out
                              |session/remove-message $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:map m)
                                    match
                                      get m $ EdnValue :tag |id
                                      (:some v)
                                        match v
                                          (:string id)
                                            Some $ app.schema/RemoteOp :session/remove-message id
                                          _ None
                                      (:none) None
                                  (:string id)
                                    Some $ app.schema/RemoteOp :session/remove-message id
                                  _ None
                                , None
                              |router/change $ if (= 2 len)
                                Some $ app.schema/RemoteOp :router/change $ edn->tag-map
                                  .unwrap $ .get items 1
                                , None
                              |snippet/create $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string s)
                                    Some $ app.schema/RemoteOp :snippet/create s
                                  _ None
                                , None
                              |snippet/create-file $ if (= 3 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string url)
                                    match
                                      .unwrap $ .get items 2
                                      (:tag kind)
                                        Some $ app.schema/RemoteOp :snippet/create-file url $ to-tag kind
                                      _ None
                                  _ None
                                , None
                              |snippet/remove-one $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string id)
                                    Some $ app.schema/RemoteOp :snippet/remove-one id
                                  _ None
                                , None
                              |session/show-all $ Some $ app.schema/RemoteOp :session/show-all
                              |effect/persist $ Some $ app.schema/ServiceOp :effect/persist
                              |effect/ping $ Some $ app.schema/ServiceOp :effect/ping
                              |reel/reset $ Some $ app.schema/ServiceOp :reel/reset
                              |reel/merge $ Some $ app.schema/ServiceOp :reel/merge
                              |session/connect $ Some $ app.schema/ConnectionOp :session/connect
                              |session/disconnect $ Some $ app.schema/ConnectionOp :session/disconnect
                              name None
                    _ None
          :schema $ quote $ Fn String
            -> $ Option ServerOp
          :tests $ [] $ %{} 'TestEntry (:name |wire-frame-and-nominal-roundtrip)
            :code $ quote $ let
                creds $ app.schema/Credentials :username |alice :password |secret
                login-op $ app.schema/RemoteOp :user/log-in creds
                signup-op $ app.schema/RemoteOp :user/sign-up creds
                logout-op $ app.schema/RemoteOp :user/log-out
                create-op $ app.schema/RemoteOp :snippet/create "|hello world"
                file-op $ app.schema/RemoteOp :snippet/create-file |https://cp.topix.im/a.png :image
                dismiss-op $ app.schema/RemoteOp :session/remove-message |toast-1
                ping-op $ app.schema/ServiceOp :effect/ping
              assert= (Some login-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire-frame login-op
              assert= (Some login-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire login-op
              assert= (Some signup-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire-frame signup-op
              assert= (Some signup-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire signup-op
              assert= (Some logout-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire-frame logout-op
              assert= (Some logout-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire logout-op
              assert= (Some create-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire-frame create-op
              assert= (Some file-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire-frame file-op
              assert= (Some file-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire file-op
              assert= (Some dismiss-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire-frame dismiss-op
              assert= (Some dismiss-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/remote-op-to-wire dismiss-op
              assert= (Some ping-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/service-op-to-wire-frame ping-op
              assert= (Some ping-op)
                app.schema/parse-server-op $ format-cirru-edn $ app.schema/service-op-to-wire ping-op
        'remote-op-to-wire $ %{} 'CodeEntry
          :code $ quote $ defn remote-op-to-wire (op)
            match op
              (:user/log-in credentials)
                RemoteWireOp :user/log-in $ [] (:username credentials) (:password credentials)
              (:user/sign-up credentials)
                RemoteWireOp :user/sign-up $ [] (:username credentials) (:password credentials)
              (:user/log-out) (RemoteWireOp :user/log-out)
              (:session/remove-message id)
                RemoteWireOp :session/remove-message $ {} $ :id id
              (:router/change value) (RemoteWireOp :router/change value)
              (:snippet/create value) (RemoteWireOp :snippet/create value)
              (:snippet/create-file value other) (RemoteWireOp :snippet/create-file value other)
              (:snippet/remove-one value) (RemoteWireOp :snippet/remove-one value)
              (:session/show-all) (RemoteWireOp :session/show-all)
          :schema $ quote $ Fn RemoteOp (-> RemoteWireOp)
        'remote-op-to-wire-frame $ %{} 'CodeEntry
          :code $ quote $ defn remote-op-to-wire-frame (op)
            let
                empty-wire $ assert-type ([]) (List DataValue)
              match op
                (:user/log-in credentials)
                  -> empty-wire (conj :user/log-in)
                    conj $ [] (:username credentials) (:password credentials)
                (:user/sign-up credentials)
                  -> empty-wire (conj :user/sign-up)
                    conj $ [] (:username credentials) (:password credentials)
                (:user/log-out) (conj empty-wire :user/log-out)
                (:session/remove-message id)
                  -> empty-wire (conj :session/remove-message)
                    conj $ {} $ :id id
                (:router/change value)
                  -> empty-wire (conj :router/change) (conj value)
                (:snippet/create value)
                  -> empty-wire (conj :snippet/create) (conj value)
                (:snippet/create-file value other)
                  -> empty-wire (conj :snippet/create-file) (conj value) (conj other)
                (:snippet/remove-one value)
                  -> empty-wire (conj :snippet/remove-one) (conj value)
                (:session/show-all) (conj empty-wire :session/show-all)
          :schema $ quote $ Fn RemoteOp
            -> $ List DataValue
        'router $ %{} 'CodeEntry
          :code $ quote $ def router
            {} (:name None) (:title None)
              :data $ {}
              :router None
          :schema $ quote $ Map Tag DataValue
        'service-op-to-wire $ %{} 'CodeEntry
          :code $ quote $ defn service-op-to-wire (op)
            match op
              (:effect/ping) (ServiceOp :effect/ping)
              (:effect/persist) (ServiceOp :effect/persist)
              (:reel/reset) (ServiceOp :reel/reset)
              (:reel/merge) (ServiceOp :reel/merge)
          :schema $ quote $ Fn ServiceOp (-> ServiceOp)
        'service-op-to-wire-frame $ %{} 'CodeEntry
          :code $ quote $ defn service-op-to-wire-frame (op)
            match op
              (:effect/ping) ([] :effect/ping)
              (:effect/persist) ([] :effect/persist)
              (:reel/reset) ([] :reel/reset)
              (:reel/merge) ([] :reel/merge)
          :schema $ quote $ Fn ServiceOp
            -> $ List Tag
        'session $ %{} 'CodeEntry
          :code $ quote $ def session
            {} (:user-id None) (:id None) (:nickname None)
              :router $ {} (:name :home) (:data None) (:router None)
              :messages $ {}
              :show-all? false
          :schema $ quote $ Map Tag DataValue
        'snippet $ %{} 'CodeEntry
          :code $ quote $ def snippet
            {} (:id None) (:content |) (:time 0) (:author-id None) (:type :text)
          :schema $ quote $ Map Tag DataValue
        'twig-key->data-value $ %{} 'CodeEntry
          :code $ quote $ defn twig-key->data-value (k)
            match k
              (:tag t) (to-tag t)
              (:string s) s
              (:number n) n
          :schema $ quote $ Fn recollect.edn-diff/TwigKey (-> DataValue)
        'twig-val->data-value $ %{} 'CodeEntry
          :code $ quote $ defn twig-val->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:list items) (map items twig-val->data-value)
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl entries init $ fn (acc entry)
                    assoc acc
                      twig-key->data-value $ :key entry
                      twig-val->data-value $ :val entry
          :schema $ quote $ Fn recollect.edn-diff/TwigVal (-> DataValue)
        'twig-val->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn twig-val->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl entries init $ fn (acc entry)
                    match (:key entry)
                      (:tag t)
                        assoc acc (to-tag t)
                          twig-val->data-value $ :val entry
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :schema $ quote $ Fn recollect.edn-diff/TwigVal
            -> $ Map Tag DataValue
        'update-session $ %{} 'CodeEntry
          :code $ quote $ defn update-session (db sid f)
            let
                sessions $ decode-map-as
                  .unwrap-or (get db :sessions) ({})
                  Map Number $ Map Tag app.schema/DataValue
                current $ .unwrap-or (get sessions sid) ({})
                next-session $ f current
              assoc db :sessions $ assoc sessions sid next-session
          :schema $ quote $ Fn (Map Tag DataValue) Number
            Fn (Map Tag DataValue)
              -> $ Map Tag DataValue
            -> $ Map Tag DataValue
        'user $ %{} 'CodeEntry
          :code $ quote $ def user
            {} (:name None) (:id None) (:nickname None) (:avatar None) (:password None) (:token None)
          :schema $ quote $ Map Tag (Option String)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.schema $ :require (wss.wire :as wss-wire)
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :code $ quote $ defref *client-caches ({})
          :schema $ quote $ Ref (Map Number recollect.edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                merge schema/database $ match
                  edn:parse $ read-file storage-file
                  (:ok edn) (schema/edn->tag-map edn)
                  (:err detail)
                    raise $ str "|Failed to parse storage.cirru: " detail
              do (println "|Found no data") schema/database
          :schema $ quote $ Ref (Map Tag schema/DataValue)
        '*reader-reel $ %{} 'CodeEntry
          :code $ quote $ defref *reader-reel @*reel
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
        '*reel $ %{} 'CodeEntry
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
        'as-list $ %{} 'CodeEntry
          :code $ quote $ defn as-list (value)
            decode-map-as value $ List $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ List $ Map Tag schema/DataValue
            :generics Input
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op sid)
            let
                op-id $ to-string $ generate-id!
                op-time $ get-timestamp $ get-time!
              if config/dev? $ println |Dispatch!
                match op
                  (app.schema/RemoteOp action) (nth action 0)
                  (app.schema/ConnectionOp action) (nth action 0)
                  (app.schema/ServiceOp action) (nth action 0)
                , sid
              match op
                (app.schema/ServiceOp control)
                  match control
                    (:effect/persist) (persist-db!)
                    (:effect/ping) (wss-send! sid "|[] :effect/pong")
                    (:reel/reset)
                      reset! *reel $ struct-with @*reel
                        :db $ :base @*reel
                        :records $ []
                    (:reel/merge)
                      reset! *reel $ struct-with @*reel
                        :base $ :db @*reel
                        :records $ []
                        :merged? true
                (app.schema/RemoteOp action)
                  reset! *reel $ reel-reducer @*reel updater action sid op-id op-time config/dev?
                (app.schema/ConnectionOp action)
                  reset! *reel $ reel-reducer @*reel updater action sid op-id op-time config/dev?
              , &unit
          :schema $ quote $ Fn schema/ServerOp Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry
          :code $ quote $ defn get-backup-path! ()
            let
                now $ extract-time $ get-time!
              join-path $ [] calcit-dirname |backups
                str $ .unwrap-or (get now :month) 0
                str
                  .unwrap-or (get now :day) 0
                  , |-snapshot.cirru
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                p? $ get-env |port
                port $ decode-map-as
                  if (.some? p?)
                    match
                      parse-float $ .unwrap-or p? |0
                      (:ok value) value
                      (:err source)
                        raise $ str "|Invalid port: " source
                    :port config/site
                  , 'Number
              run-server! port
              println $ str "|Server started on port:" port
            ; "|init it before doing multi-threading"
            identity @*reader-reel
            set-interval! 200 $ fn () $ render-loop!
            set-interval! 600000 $ fn () $ persist-db!
            on-control-c on-exit!
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-request! $ %{} 'CodeEntry
          :code $ quote $ defn on-request! (req)
            let
                reel @*reel
                db $ :db reel
                empty-snippets $ []
                snippets $ ->
                  as-list $ .unwrap-or (get db :snippets) empty-snippets
                  take-last 12
                  , with-cpu-time
                headers $ assert-type
                  {} (:content-type |text/cirru-edn) (:Access-Control-Allow-Origin |*)
                  Map HeaderName String
                body $ format-cirru-edn $ {} (:snippets-list snippets)
              Response :code 200 :headers headers :body body
          :schema $ quote $ Fn Request (-> Response) (:features :io :state)
        'persist-db! $ %{} 'CodeEntry
          :code $ quote $ defn persist-db! ()
            let
                reel @*reel
                file-content $ format-cirru-edn $ assoc (:db reel) :sessions ({})
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (println |Code_updated)
            if (not config/dev?) (raise |reloading_only_happens_in_dev_mode)
            reset! *reader-reel $ deref *reel
            sync-clients! $ deref *reader-reel
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'run-server! $ %{} 'CodeEntry
          :code $ quote $ defn run-server! (port)
            wss-serve! (&{} :port port)
              fn (data)
                match data
                  (:connect sid)
                    do
                      dispatch! (app.schema/ConnectionOp :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    match (schema/parse-server-op msg)
                      (:some op) (dispatch! op sid)
                      (:none) (eprintln "|Invalid Copyboard wire operation")
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (app.schema/ConnectionOp :session/disconnect) sid
                  _ $ println "|unknown data:" data
                , &unit
            serve-http-typed!
              Some $ decode-map-as
                {}
                  :port $ :http-port config/site
                  :host |0.0.0.0
                Map Tag ServerOptionValue
              fn (req) (on-request! req)
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ :storage-file config/site
              str calcit-dirname |/ $ :storage-file config/site
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry
          :code $ quote $ defn sync-clients! (reel)
            wss-each! $ fn (sid)
              let
                  reel-state reel
                  db $ :db reel-state
                  reel-length $ .len $ :records reel-state
                  session $ match (get db :sessions)
                    (:none) ({})
                    (:some raw-sessions)
                      match
                        try-decode-map-as raw-sessions $ Map Number $ Map Tag app.schema/DataValue
                        (:ok sessions)
                          .unwrap-or (get sessions sid) ({})
                        (:err _) ({})
                  old-store $ get (deref *client-caches) sid
                  new-store $ twig-container db session reel-length
                  next-twig $ schema/data-value->twig-val new-store
                  frame? $ diff-client-twig old-store next-twig
                match frame?
                  (:some frame)
                    do (wss-send! sid frame) (swap! *client-caches assoc sid next-twig)
                  (:none) &unit
              , &unit
          :schema $ quote $ Fn
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
            -> Unit
            :features :io :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.server $ :require (app.schema :as schema)
          app.updater :refer $ updater
          cumulo-reel.core :refer $ reel-reducer
          app.config :as config
          app.twig.container :refer $ twig-container
          wss.core :refer $ wss-serve! wss-send! wss-each!
          app.$meta :refer $ calcit-dirname
          calcit.std.fs :refer $ path-exists? check-write-file!
          calcit.std.time :refer $ set-interval!
          calcit.std.date :refer $ extract-time get-timestamp get-time!
          calcit.std.path :refer $ join-path
          recollect.edn-diff :refer $ diff-client-twig
          http.core :refer $ HeaderName Request Response ServerOptionValue serve-http-typed!
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'button $ %{} 'CodeEntry
          :code $ quote $ def button
            merge ui/button $ {} $ :background-color :white
          :schema $ quote $ Map Tag respo-ui.schema/StyleValue
        'link $ %{} 'CodeEntry
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :schema $ quote $ Map Tag respo-ui.schema/StyleValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.style $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'as-tag-map $ %{} 'CodeEntry
          :code $ quote $ defn as-tag-map (value)
            decode-map-as value $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ Map Tag app.schema/DataValue
            :generics Input
        'session-user-id $ %{} 'CodeEntry
          :code $ quote $ defn session-user-id (session)
            match (get session :user-id)
              (:none) None
              (:some raw)
                match (try-decode-map-as raw 'String)
                  (:ok id) (Some id)
                  (:err _) None
          :schema $ quote $ Fn (Map Tag V)
            -> $ Option String
            :generics V
            :open :decode
        'twig-container $ %{} 'CodeEntry
          :code $ quote $ defn twig-container (db session reel-length)
            let
                user-id $ session-user-id session
                logged-in? $ .some? user-id
                router $ as-tag-map $ .unwrap-or (get session :router) ({})
                sessions $ decode-map-as
                  .unwrap-or (get db :sessions) ({})
                  Map Number $ Map Tag app.schema/DataValue
                users $ decode-map-as
                  .unwrap-or (get db :users) ({})
                  Map String $ Map Tag app.schema/DataValue
                show-all? $ decode-map-as
                  .unwrap-or (get session :show-all?) false
                  , 'Bool
                all-snippets $ decode-map-as
                  .unwrap-or (get db :snippets) ([])
                  List $ Map Tag app.schema/DataValue
                base-data $ assert-type
                  {} (:logged-in? logged-in?) (:session session)
                    :count $ decode-map-as
                      .unwrap-or (get db :count) 0
                      , 'Number
                    :reel-length reel-length
                  Map Tag app.schema/DataValue
                snippets $ if show-all? all-snippets $ with-cpu-time (take-last all-snippets 12)
                router-name $ match
                  try-decode-map-as
                    .unwrap-or (get router :name) :unknown
                    , 'Tag
                  (:ok tag) tag
                  (:err _) :unknown
              merge base-data $ if logged-in?
                assert-type
                  {}
                    :user $ twig-user $ .unwrap-or
                      get users $ .unwrap user-id
                      {}
                    :router $ assoc router :data $ if (= router-name :profile) (twig-members sessions users) ({})
                    :count $ .len sessions
                    :color $ rand-hex-color!
                    :snippets snippets
                    :show-all? show-all?
                  Map Tag app.schema/DataValue
                {}
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Tag app.schema/DataValue) Number
            -> $ Map Tag app.schema/DataValue
            :features :io :js-ffi
        'twig-members $ %{} 'CodeEntry
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (k session)
              MapEntryDecision :keep k $ match (session-user-id session)
                (:none) |unknown
                (:some id)
                  match (get users id)
                    (:none) |unknown
                    (:some user)
                      match (get user :name)
                        (:none) |unknown
                        (:some raw) (decode-map-as raw String)
          :schema $ quote $ Fn
            Map Number $ Map Tag SessionValue
            Map String $ Map Tag UserValue
            -> $ Map Number String
            :generics SessionValue UserValue
          :tests $ [] $ %{} 'TestEntry (:name |members-preserve-unknown-and-names)
            :code $ quote $ let
                sessions $ decode-map-as
                  match
                    edn:parse "|{} (1 $ {} $ :user-id nil) (2 $ {} $ :user-id |u1) (3 $ {} $ :user-id |u2)"
                    (:ok v) v
                    (:err e) (raise e)
                  Map Number $ Map Tag Dynamic
                users $ decode-map-as
                  {}
                    |u1 $ {} $ :name |Alice
                    |u2 $ {}
                  Map String $ Map Tag Dynamic
              assert=
                {} (1 |unknown) (2 |Alice) (3 |unknown)
                twig-members sessions users
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.container $ :require
          app.twig.user :refer $ twig-user
          calcit.std.rand :refer $ rand-hex-color!
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry
          :code $ quote $ defn twig-user (user) (dissoc user :password)
          :schema $ quote $ Fn (Map Tag V)
            -> $ Map Tag V
            :generics V
          :tests $ [] $ %{} 'TestEntry (:name |strips-password-preserves-fields)
            :code $ quote $ let
                user $ {} (:name |Alice) (:password |secret) (:role |editor)
                view $ twig-user user
              assert-type view $ Map Tag String
              assert=
                {} (:name |Alice) (:role |editor)
                , view
              assert= false $ .contains-key? view :password
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.user $ :require
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (app.schema/ConnectionOp event)
                match event
                  (:session/connect) (session/connect db sid op-id op-time)
                  (:session/disconnect) (session/disconnect db sid op-id op-time)
              (app.schema/RemoteOp action)
                match action
                  (:user/log-in op-data) (user/log-in db op-data sid op-id op-time)
                  (:user/sign-up op-data) (user/sign-up db op-data sid op-id op-time)
                  (:user/log-out) (user/log-out db sid)
                  (:session/remove-message op-data) (session/remove-message db op-data sid op-id op-time)
                  (:router/change op-data) (router/change db op-data sid op-id op-time)
                  (:snippet/create op-data) (snippet/create db op-data sid op-id op-time)
                  (:snippet/create-file url kind) (snippet/create-file db url kind sid op-id op-time)
                  (:snippet/remove-one op-data) (snippet/remove-one db op-data sid op-id op-time)
                  (:session/show-all) (session/show-all db sid)
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/RecordOp Number String Number
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.updater.snippet :as snippet)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry
          :code $ quote $ defn change (db op-data session-id op-id op-time)
            app.schema/update-session db session-id $ fn (session) (assoc session :router op-data)
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Tag app.schema/DataValue) Number String Number
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'connect $ %{} 'CodeEntry
          :code $ quote $ defn connect (db session-id op-id op-time)
            app.schema/update-session db session-id $ fn (_current)
              merge schema/session $ assert-type
                {} $ :id session-id
                Map Tag schema/DataValue
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number String Number
            -> $ Map Tag schema/DataValue
        'disconnect $ %{} 'CodeEntry
          :code $ quote $ defn disconnect (db session-id op-id op-time)
            let
                sessions $ decode-map-as
                  .unwrap-or (get db :sessions) ({})
                  Map Number $ Map Tag app.schema/DataValue
              assoc db :sessions $ dissoc sessions session-id
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number String Number
            -> $ Map Tag schema/DataValue
        'remove-message $ %{} 'CodeEntry
          :code $ quote $ defn remove-message (db message-id sid op-id op-time)
            app.schema/update-session db sid $ fn (session)
              let
                  messages $ decode-map-as
                    .unwrap-or (get session :messages) ({})
                    Map String app.schema/DataValue
                assoc session :messages $ .dissoc messages message-id
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number String Number
            -> $ Map Tag schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |legacy-wire-id-removes-only-target)
            :code $ quote $ let
                id |toast-1
                message $ {} (:id id) (:text |dismissed)
                wire $ app.schema/RemoteWireOp :session/remove-message $ assoc message :other |legacy
                db $ {} $ :sessions
                  {} $ 1 $ {}
                    :messages $ {} (id message)
                      |toast-2 $ {} $ :id |toast-2
                next $ match (app.schema/decode-server-op wire)
                  (:some op)
                    match op
                      (app.schema/RemoteOp action)
                        match action
                          (:session/remove-message message-id) (remove-message db message-id 1 |operation 0)
                          _ $ raise "|Expected a remove-message operation"
                      _ $ raise "|Expected a remote operation"
                  (:none) (raise "|Expected a valid message id")
                messages $ match (get next :sessions)
                  (:some raw-sessions)
                    match
                      try-decode-map-as raw-sessions $ Map Number $ Map Tag app.schema/DataValue
                      (:ok sessions)
                        match (get sessions 1)
                          (:some session) (get session :messages)
                          (:none) None
                      (:err _) None
                  (:none) None
              assert=
                Some $ {} $ |toast-2
                  {} $ :id |toast-2
                , messages
              assert= None $ app.schema/parse-server-op "|:: :session/remove-message $ {} $ :id 42"
              assert=
                app.schema/RemoteWireOp :session/remove-message $ {} $ :id id
                app.schema/remote-op-to-wire $ app.schema/RemoteOp :session/remove-message id
        'show-all $ %{} 'CodeEntry
          :code $ quote $ defn show-all (db sid)
            app.schema/update-session db sid $ fn (session) (assoc session :show-all? true)
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number
            -> $ Map Tag schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.session $ :require (app.schema :as schema)
    'app.updater.snippet $ %{} 'FileEntry
      :defs $ {}
        'as-snippets $ %{} 'CodeEntry
          :code $ quote $ defn as-snippets (value)
            decode-map-as value $ List $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ List $ Map Tag schema/DataValue
            :generics Input
        'create $ %{} 'CodeEntry
          :code $ quote $ defn create (db op-data sid op-id op-time)
            let
                ss $ as-snippets $ .unwrap-or (get db :snippets) ([])
                item $ merge schema/snippet $ assert-type
                  {} (:id op-id) (:content op-data) (:time op-time)
                  Map Tag schema/DataValue
              assoc db :snippets $ conj ss item
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number String Number
            -> $ Map Tag schema/DataValue
        'create-file $ %{} 'CodeEntry
          :code $ quote $ defn create-file (db url kind sid op-id op-time)
            let
                ss $ as-snippets $ .unwrap-or (get db :snippets) ([])
                item $ merge schema/snippet $ assert-type
                  {} (:id op-id) (:content url) (:time op-time) (:type kind) (:url url)
                  Map Tag schema/DataValue
              assoc db :snippets $ conj ss item
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Tag Number String Number
            -> $ Map Tag schema/DataValue
        'remove-one $ %{} 'CodeEntry
          :code $ quote $ defn remove-one (db snippet-id sid op-id op-time)
            update db :snippets $ fn (snippets)
              filter-not (as-snippets snippets)
                fn (s)
                  = (Some snippet-id) (get s :id)
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number String Number
            -> $ Map Tag schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |remove-matching-id)
            :code $ quote $ assert=
              [] $ {} $ :id |keep
              .unwrap $ get
                remove-one
                  {} $ :snippets $ []
                    {} $ :id |drop
                    {} $ :id |keep
                  , |drop 1 |op 0
                , :snippets
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.snippet $ :require (app.schema :as schema)
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'as-map $ %{} 'CodeEntry
          :code $ quote $ defn as-map (value)
            decode-map-as value $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ Map Tag app.schema/DataValue
            :generics Input
        'as-users $ %{} 'CodeEntry
          :code $ quote $ defn as-users (value)
            decode-map-as value $ Map app.schema/DataValue $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ Map app.schema/DataValue $ Map Tag app.schema/DataValue
            :generics Input
        'log-in $ %{} 'CodeEntry
          :code $ quote $ defn log-in (db op-data sid op-id op-time)
            let
                username $ :username op-data
                password $ :password op-data
                maybe-user $ find
                  map
                    map-entries $ as-users $ .unwrap-or (get db :users) ({})
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as
                        .unwrap-or (get user :name) |unknown
                        , String
                      (:ok name) (= username name)
                      (:err _) false
              app.schema/update-session db sid $ fn (session)
                if (.some? maybe-user)
                  if
                    match
                      try-decode-map-as
                        .unwrap-or
                          get (unwrap-user maybe-user) :password
                          , |unknown
                        , String
                      (:ok digest)
                        = (md5 password) digest
                      (:err _) false
                    assoc session :user-id $ .unwrap-or
                      get (unwrap-user maybe-user) :id
                      , |unknown
                    let
                        messages $ decode-map-as
                          .unwrap-or (get session :messages) ({})
                          Map String app.schema/DataValue
                        msg $ assert-type
                          {} (:id op-id)
                            :text $ str "|Wrong password for " username
                          Map Tag app.schema/DataValue
                      assoc session :messages $ assoc messages op-id msg
                  let
                      messages $ decode-map-as
                        .unwrap-or (get session :messages) ({})
                        Map String app.schema/DataValue
                      msg $ assert-type
                        {} (:id op-id)
                          :text $ str "|No user named: " username
                        Map Tag app.schema/DataValue
                    assoc session :messages $ assoc messages op-id msg
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/Credentials Number String Number
            -> $ Map Tag app.schema/DataValue
        'log-out $ %{} 'CodeEntry
          :code $ quote $ defn log-out (db session-id)
            app.schema/update-session db session-id $ fn (session) (assoc session :user-id None)
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) Number
            -> $ Map Tag app.schema/DataValue
        'sign-up $ %{} 'CodeEntry
          :code $ quote $ defn sign-up (db op-data sid op-id op-time)
            let
                username $ :username op-data
                password $ :password op-data
                users $ as-users $ .unwrap-or (get db :users) ({})
                maybe-user $ find
                  map (map-entries users)
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as
                        .unwrap-or (get user :name) |unknown
                        , String
                      (:ok name) (= username name)
                      (:err _) false
              if (.some? maybe-user)
                app.schema/update-session db sid $ fn (session)
                  let
                      messages $ decode-map-as
                        .unwrap-or (get session :messages) ({})
                        Map String app.schema/DataValue
                      msg $ assert-type
                        {} (:id op-id)
                          :text $ str "|Name is taken: " username
                        Map Tag app.schema/DataValue
                    assoc session :messages $ assoc messages op-id msg
                let
                    new-user $ assert-type
                      {} (:id op-id) (:name username) (:nickname username)
                        :password $ md5 password
                        :avatar None
                      Map Tag app.schema/DataValue
                    db-with-session $ app.schema/update-session db sid $ fn (session) (assoc session :user-id op-id)
                  assoc db-with-session :users $ assoc users op-id new-user
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/Credentials Number String Number
            -> $ Map Tag app.schema/DataValue
        'unwrap-user $ %{} 'CodeEntry
          :code $ quote $ defn unwrap-user (value)
            match value
              (:some v) v
              (:none)
                assert-type ({}) (Map Tag V)
          :schema $ quote $ Fn
            Option $ Map Tag V
            -> $ Map Tag V
            :generics V
          :tests $ [] $ %{} 'TestEntry (:name |preserves-user-or-empty)
            :code $ quote $ do
              assert=
                {} (:name |alice) (:extra |keep)
                unwrap-user $ Some $ {} (:name |alice) (:extra |keep)
              assert= ({})
                unwrap-user $ assert-type None $ Option (Map Tag String)
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.user $ :require
          calcit.std.hash :refer $ md5
    'app.wasi.config $ %{} 'FileEntry
      :defs $ {}
        'AppConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct AppConfig (:unionid-token String) (:jwt-secret Buffer) (:session-key Buffer) (:cookie-name String)
            :invite-code $ Option String
            :dev-mode Bool
            :cos-secret-id $ Option String
            :cos-secret-key $ Option String
            :cos-bucket $ Option String
            :cos-region String
            :cos-public-base-url $ Option String
            :cos-prefix String
          :schema $ quote StructDef
        'build-app-config $ %{} 'CodeEntry
          :code $ quote $ defn build-app-config
            app-env unionid-tok jwt-sec session-key-raw invite-code cos-secret-id cos-secret-key cos-bucket cos-region cos-public-base-url cos-prefix
            fn-type $ Fn (Option String) (Option String) (Option String) (Option String) (Option String) (Option String) (Option String) (Option String) (Option String) (Option String) (Option String)
              -> $ Result AppConfig String
            let
                dev? $ dev-env? app-env
                region $ match (non-empty-opt cos-region)
                  (:some r) r
                  (:none) |ap-shanghai
                prefix $ match (non-empty-opt cos-prefix)
                  (:some p) p
                  (:none) |copyboard/
              match (resolve-secret unionid-tok dev? |copyboard-dev-unionid-token-2026 |UNIONID_AUTH_TOKEN)
                (:err msg) (Result :err msg)
                (:ok resolved-unid)
                  match (resolve-secret jwt-sec dev? |copyboard-dev-jwt-hs256-secret-key-2026! |APP_JWT_SECRET)
                    (:err msg) (Result :err msg)
                    (:ok resolved-jwt-str)
                      let
                          jwt-buf $ .to-utf8-bytes resolved-jwt-str
                        if
                          < (.len jwt-buf) 32
                          Result :err "|APP_JWT_SECRET must be at least 32 UTF-8 bytes for HS256"
                          match
                            resolve-secret session-key-raw dev? |0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef |APP_SESSION_KEY
                            (:err msg) (Result :err msg)
                            (:ok resolved-session-raw)
                              match (parse-session-key resolved-session-raw)
                                (:err msg) (Result :err msg)
                                (:ok session-buf)
                                  Result :ok $ AppConfig :unionid-token resolved-unid :jwt-secret jwt-buf :session-key session-buf :cookie-name |copyboard_session :invite-code (non-empty-opt invite-code) :dev-mode dev? :cos-secret-id (non-empty-opt cos-secret-id) :cos-secret-key (non-empty-opt cos-secret-key) :cos-bucket (non-empty-opt cos-bucket) :cos-region region :cos-public-base-url (non-empty-opt cos-public-base-url) :cos-prefix prefix
          :tests $ [] $ %{} 'TestEntry (:name |config-fail-closed-and-cos-defaults)
            :code $ quote $ do
              assert= true $ .err? $ app.wasi.config/build-app-config None None None None None None None None None None None
              assert= true $ .err? $ app.wasi.config/build-app-config (Some |dev) None None (Some |short-key) None None None None None None None
              match
                app.wasi.config/build-app-config (Some |dev) None None None None None None None None None None
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= true $ :dev-mode cfg
                    assert= |copyboard_session $ :cookie-name cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= None $ :invite-code cfg
                    assert= false $ app.wasi.config/cos-configured? cfg
                    assert= |ap-shanghai $ :cos-region cfg
                    assert= |copyboard/ $ :cos-prefix cfg
              match
                app.wasi.config/build-app-config (Some |prod) (Some |unid-tok) (Some |0123456789abcdef0123456789abcdef) (Some |0123456789abcdef0123456789abcdef) (Some |secret-invite) (Some |AKIDtest) (Some |KEYtest) (Some |bucket-123) (Some |ap-beijing) (Some |https://cdn.example.com) (Some |uploads/)
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= false $ :dev-mode cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= (Some |secret-invite) (:invite-code cfg)
                    assert= true $ app.wasi.config/cos-configured? cfg
                    assert= |ap-beijing $ :cos-region cfg
                    assert= |uploads/ $ :cos-prefix cfg
            :tags $ #{} :pure
        'cos-configured? $ %{} 'CodeEntry $ :code
          quote $ defn cos-configured? (cfg)
            fn-type $ Fn AppConfig $ -> Bool
            match (:cos-secret-id cfg)
              (:none) false
              (:some _)
                match (:cos-secret-key cfg)
                  (:none) false
                  (:some _)
                    match (:cos-bucket cfg)
                      (:none) false
                      (:some _) true
        'dev-env? $ %{} 'CodeEntry $ :code
          quote $ defn dev-env? (env-opt)
            fn-type $ Fn (Option String) (-> Bool)
            match env-opt
              (:none) false
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  or (= trimmed |dev)
                    or (= trimmed |development) (= trimmed |local)
        'load-app-config $ %{} 'CodeEntry $ :code
          quote $ defn load-app-config ()
            fn-type $ Fn
              -> $ Result AppConfig String
              :features :env :io
            let
                session-key-env $ match
                  non-empty-opt $ get-env |APP_SESSION_KEY
                  (:some v) (Some v)
                  (:none) (get-env |APP_COOKIE_KEY_HEX)
              build-app-config (get-env |APP_ENV) (get-env |UNIONID_AUTH_TOKEN) (get-env |APP_JWT_SECRET) session-key-env (get-env |APP_INVITE_CODE) (get-env |COS_SECRET_ID) (get-env |COS_SECRET_KEY) (get-env |COS_BUCKET) (get-env |COS_REGION) (get-env |COS_PUBLIC_BASE_URL) (get-env |COS_PREFIX)
        'non-empty-opt $ %{} 'CodeEntry $ :code
          quote $ defn non-empty-opt (opt)
            fn-type $ Fn (Option String)
              -> $ Option String
            match opt
              (:none) None
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  if (.empty? trimmed) None $ Some trimmed
        'parse-session-key $ %{} 'CodeEntry $ :code
          quote $ defn parse-session-key (raw)
            fn-type $ Fn String $ -> (Result Buffer String)
            if
              = (.len raw) 64
              match (hex->buffer raw)
                (:ok buf)
                  if
                    = (.len buf) 32
                    Result :ok buf
                    Result :err "|APP_SESSION_KEY decoded hex length must be 32 bytes"
                (:err _)
                  Result :err "|APP_SESSION_KEY (64 chars) is not valid hexadecimal"
              let
                  raw-buf $ .to-utf8-bytes raw
                if
                  = (.len raw-buf) 32
                  Result :ok raw-buf
                  Result :err "|APP_SESSION_KEY must be 64 hex characters or 32 UTF-8 bytes"
        'resolve-secret $ %{} 'CodeEntry $ :code
          quote $ defn resolve-secret (opt dev? dev-fallback env-name)
            fn-type $ Fn (Option String) Bool String String $ -> (Result String String)
            match (non-empty-opt opt)
              (:some val) (Result :ok val)
              (:none)
                if dev? (Result :ok dev-fallback)
                  Result :err $ str "|missing required secret environment variable " env-name "| (set APP_ENV=dev to allow local development defaults)"
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.config $ :require
          calcit.web.auth :refer $ hex->buffer
    'app.wasi.cos $ %{} 'FileEntry
      :defs $ {}
        'CosPresignResult $ %{} 'CodeEntry
          :code $ quote $ defstruct CosPresignResult (:upload-url String) (:public-url String) (:object-key String) (:content-type String)
          :schema $ quote StructDef
        'byte->hex $ %{} 'CodeEntry $ :code
          quote $ defn byte->hex (b)
            fn-type $ Fn Number $ -> String
            str
              nibble->hex-char $ floor $ / b 16
              nibble->hex-char $ u-rem b 16
        'byte-at $ %{} 'CodeEntry $ :code
          quote $ defn byte-at (bs idx)
            fn-type $ Fn (List Number) Number $ -> Number
            match (.get bs idx)
              (:some b) b
              (:none) 0
        'bytes->hex $ %{} 'CodeEntry $ :code
          quote $ defn bytes->hex (bs)
            fn-type $ Fn (List Number) (-> String)
            bytes->hex-loop bs 0 (.len bs) |
        'bytes->hex-loop $ %{} 'CodeEntry $ :code
          quote $ defn bytes->hex-loop (bs idx n acc)
            fn-type $ Fn (List Number) Number Number String $ -> String
            if (>= idx n) acc $ match (.get bs idx)
              (:none) acc
              (:some b)
                recur bs (+ idx 1) n $ str acc $ byte->hex b
        'hex->bytes-loop $ %{} 'CodeEntry $ :code
          quote $ defn hex->bytes-loop (hex idx n acc)
            fn-type $ Fn String Number Number (List Number)
              -> $ List Number
            if
              >= (+ idx 1) n
              , acc $ let
                  hi $ hex-nibble-val $ .slice hex idx
                    Some $ + idx 1
                  lo $ hex-nibble-val $ .slice hex (+ idx 1)
                    Some $ + idx 2
                recur hex (+ idx 2) n $ .append acc $ + (* hi 16) lo
        'hex-nibble-val $ %{} 'CodeEntry $ :code
          quote $ defn hex-nibble-val (ch)
            fn-type $ Fn String $ -> Number
            let
                c $ get-char-code ch
              cond
                  and (>= c 48) (<= c 57)
                  - c 48
                (and (>= c 97) (<= c 102))
                  - c 87
                (and (>= c 65) (<= c 70))
                  - c 55
                true 0
        'hmac-sha1-bytes $ %{} 'CodeEntry $ :code
          quote $ defn hmac-sha1-bytes (key-bytes msg-bytes)
            fn-type $ Fn (List Number) (List Number)
              -> $ List Number
            let
                k0 $ if
                  > (.len key-bytes) 64
                  sha1-bytes key-bytes
                  , key-bytes
                k-block $ pad-zeros-loop k0 64
                ipad $ xor-pad-loop k-block 54 0 $ []
                opad $ xor-pad-loop k-block 92 0 $ []
                inner $ sha1-bytes $ .concat ipad msg-bytes
              sha1-bytes $ .concat opad inner
        'hmac-sha1-hex $ %{} 'CodeEntry
          :code $ quote $ defn hmac-sha1-hex (key-str msg-str)
            fn-type $ Fn String String $ -> String
            bytes->hex $ hmac-sha1-bytes (string->utf8-bytes key-str) (string->utf8-bytes msg-str)
          :tests $ [] $ %{} 'TestEntry (:name |rfc2202-hmac-sha1-and-sha1-vectors)
            :code $ quote $ do
              assert= |da39a3ee5e6b4b0d3255bfef95601890afd80709 $ app.wasi.cos/sha1-hex |
              assert= |a9993e364706816aba3e25717850c26c9cd0d89d $ app.wasi.cos/sha1-hex |abc
              assert= |effcdf6ae5eb2fa2d27416d5f184df9c259a7c79 $ app.wasi.cos/hmac-sha1-hex |Jefe "|what do ya want for nothing?"
              assert= |de7c9b85b8b78aa6bc8a7a36f70a90701c9db4d9 $ app.wasi.cos/hmac-sha1-hex |key "|The quick brown fox jumps over the lazy dog"
              let
                  k20 $ app.wasi.cos/hex->bytes-loop |0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b 0 40 $ []
                  m-hi $ app.wasi.cos/string->utf8-bytes "|Hi There"
                assert= |b617318655057264e28bc0b6fb378c8ef146be00 $ app.wasi.cos/bytes->hex $ app.wasi.cos/hmac-sha1-bytes k20 m-hi
            :tags $ #{} :pure
        'i32->u32 $ %{} 'CodeEntry $ :code
          quote $ defn i32->u32 (x)
            fn-type $ Fn Number $ -> Number
            if (< x 0) (+ x 4294967296) x
        'nibble->hex-char $ %{} 'CodeEntry $ :code
          quote $ defn nibble->hex-char (n)
            fn-type $ Fn Number $ -> String
            let
                digits |0123456789abcdef
                i $ u-rem n 16
              .slice digits i $ Some $ + i 1
        'normalize-prefix $ %{} 'CodeEntry $ :code
          quote $ defn normalize-prefix (raw)
            fn-type $ Fn String $ -> String
            let
                trimmed $ .trim (.trim raw "| ") |/
              if (.empty? trimmed) | $ str trimmed |/
        'pad-zeros-loop $ %{} 'CodeEntry $ :code
          quote $ defn pad-zeros-loop (bs target)
            fn-type $ Fn (List Number) Number $ -> (List Number)
            if
              >= (.len bs) target
              , bs $ recur (.append bs 0) target
        'presign-get-url $ %{} 'CodeEntry
          :code $ quote $ defn presign-get-url (secret-id secret-key bucket region object-key now-sec ttl-sec)
            fn-type $ Fn String String String String String Number Number $ -> String
            let
                host $ str bucket |.cos. region |.myqcloud.com
                start-sec $ floor now-sec
                end-sec $ + start-sec ttl-sec
                key-time $ str start-sec |; end-sec
                sign-key $ hmac-sha1-hex secret-key key-time
                http-string $ str "|get\n/" object-key "|\n\nhost=" host "|\n"
                string-to-sign $ str "|sha1\n" key-time "|\n" (sha1-hex http-string) "|\n"
                signature $ hmac-sha1-hex sign-key string-to-sign
              str |https:// host |/ object-key |?q-sign-algorithm=sha1&q-ak= secret-id |&q-sign-time= key-time |&q-key-time= key-time |&q-header-list=host&q-url-param-list=&q-signature= signature
          :tests $ [] $ %{} 'TestEntry (:name |cos-v5-presigned-get-url-structure)
            :code $ quote $ let
                url $ app.wasi.cos/presign-get-url |AKID123 |SECRET456 |tiye-cn-1306748783 |ap-shanghai |copyboard/alice/1700000000000-a1b2c3-shot.png 1700000000 86400
                expected-prefix |https://tiye-cn-1306748783.cos.ap-shanghai.myqcloud.com/copyboard/alice/1700000000000-a1b2c3-shot.png?q-sign-algorithm=sha1&q-ak=AKID123&q-sign-time=1700000000;1700086400&q-key-time=1700000000;1700086400&q-header-list=host&q-url-param-list=&q-signature=
              assert= true $ .starts-with? url expected-prefix
              assert= true $ .includes? url |q-sign-algorithm=sha1
              assert= true $ .includes? url |q-header-list=host
              assert= true $ .includes? url |q-signature=
              assert=
                + (.len expected-prefix) 40
                .len url
            :tags $ #{} :pure
        'presign-put-url $ %{} 'CodeEntry
          :code $ quote $ defn presign-put-url
            secret-id secret-key bucket region public-base-opt prefix username ts-ms rand-hex file-name content-type ttl-seconds
            fn-type $ Fn String String String String (Option String) String String Number String String String Number $ -> CosPresignResult
            let
                safe-user $ sanitize-filename username
                safe-name $ sanitize-filename file-name
                norm-prefix $ normalize-prefix prefix
                object-key $ str norm-prefix safe-user |/ ts-ms |- rand-hex |- safe-name
                host $ str bucket |.cos. region |.myqcloud.com
                public-base $ match public-base-opt
                  (:some u) (strip-trailing-slash u)
                  (:none) (str |https:// host)
                public-url $ str public-base |/ object-key
                start-sec $ floor $ / ts-ms 1000
                end-sec $ + start-sec ttl-seconds
                key-time $ str start-sec |; end-sec
                sign-key $ hmac-sha1-hex secret-key key-time
                http-string $ str "|put\n/" object-key "|\n\nhost=" host "|\n"
                string-to-sign $ str "|sha1\n" key-time "|\n" (sha1-hex http-string) "|\n"
                signature $ hmac-sha1-hex sign-key string-to-sign
                upload-url $ str |https:// host |/ object-key |?q-sign-algorithm=sha1&q-ak= secret-id |&q-sign-time= key-time |&q-key-time= key-time |&q-header-list=host&q-url-param-list=&q-signature= signature
              CosPresignResult :upload-url upload-url :public-url public-url :object-key object-key :content-type content-type
          :tests $ [] $ %{} 'TestEntry (:name |cos-v5-presigned-put-url-structure)
            :code $ quote $ let
                res $ app.wasi.cos/presign-put-url |AKID123 |SECRET456 |my-bucket-1250000000 |ap-shanghai (Some |https://cos-sh.tiye.me/) |copyboard/ |alice 1700000000000 |a1b2c3 "|hello world.png" |image/png 600
              assert= |copyboard/alice/1700000000000-a1b2c3-hello_world.png $ :object-key res
              assert= |https://cos-sh.tiye.me/copyboard/alice/1700000000000-a1b2c3-hello_world.png $ :public-url res
              assert= |image/png $ :content-type res
              assert= true $ .starts-with? (:upload-url res) |https://my-bucket-1250000000.cos.ap-shanghai.myqcloud.com/copyboard/alice/1700000000000-a1b2c3-hello_world.png?q-sign-algorithm=sha1&q-ak=AKID123&q-sign-time=1700000000;1700000600&q-key-time=1700000000;1700000600&q-header-list=host&q-url-param-list=&q-signature=
            :tags $ #{} :pure
        'safe-filename-char? $ %{} 'CodeEntry $ :code
          quote $ defn safe-filename-char? (c)
            fn-type $ Fn Number $ -> Bool
            or
              and (>= c 48) (<= c 57)
              or
                and (>= c 65) (<= c 90)
                or
                  and (>= c 97) (<= c 122)
                  or (= c 45)
                    or (= c 95) (= c 46)
        'sanitize-filename $ %{} 'CodeEntry $ :code
          quote $ defn sanitize-filename (raw)
            fn-type $ Fn String $ -> String
            let
                trimmed $ .trim raw "| "
                cleaned $ sanitize-filename-loop trimmed 0 (.len trimmed) |
                clipped $ if
                  > (.len cleaned) 96
                  .slice cleaned 0 $ Some 96
                  , cleaned
              if
                or (.empty? clipped)
                  or (= clipped |.) (= clipped |..)
                , |file clipped
        'sanitize-filename-loop $ %{} 'CodeEntry $ :code
          quote $ defn sanitize-filename-loop (raw idx n acc)
            fn-type $ Fn String Number Number String $ -> String
            if (>= idx n) acc $ let
                ch $ .slice raw idx $ Some (+ idx 1)
                c $ get-char-code ch
                safe-ch $ if (safe-filename-char? c) ch |_
              recur raw (+ idx 1) n $ str acc safe-ch
        'sha1-blocks-loop $ %{} 'CodeEntry $ :code
          quote $ defn sha1-blocks-loop (padded offset total h0 h1 h2 h3 h4)
            fn-type $ Fn (List Number) Number Number Number Number Number Number Number $ -> (List Number)
            if (>= offset total)
              .concat
                .concat
                  .concat
                    .concat (u32->be-bytes h0) (u32->be-bytes h1)
                    u32->be-bytes h2
                  u32->be-bytes h3
                u32->be-bytes h4
              let
                  w0 $ sha1-init-words-loop padded offset 0 $ []
                  w $ sha1-extend-words-loop w0 16
                  res $ sha1-rounds-loop w 0 h0 h1 h2 h3 h4
                  nh0 $ u32-add h0 $ byte-at res 0
                  nh1 $ u32-add h1 $ byte-at res 1
                  nh2 $ u32-add h2 $ byte-at res 2
                  nh3 $ u32-add h3 $ byte-at res 3
                  nh4 $ u32-add h4 $ byte-at res 4
                recur padded (+ offset 64) total nh0 nh1 nh2 nh3 nh4
        'sha1-bytes $ %{} 'CodeEntry $ :code
          quote $ defn sha1-bytes (bytes)
            fn-type $ Fn (List Number)
              -> $ List Number
            let
                padded $ sha1-pad bytes
              sha1-blocks-loop padded 0 (.len padded) 1732584193 4023233417 2562383102 271733878 3285377520
        'sha1-extend-words-loop $ %{} 'CodeEntry $ :code
          quote $ defn sha1-extend-words-loop (w i)
            fn-type $ Fn (List Number) Number $ -> (List Number)
            if (>= i 80) w $ let
                w3 $ byte-at w $ - i 3
                w8 $ byte-at w $ - i 8
                w14 $ byte-at w $ - i 14
                w16 $ byte-at w $ - i 16
                next-w $ u32-rotl1 $ u32-xor
                  u32-xor (u32-xor w3 w8) w14
                  , w16
              recur (.append w next-w) (+ i 1)
        'sha1-hex $ %{} 'CodeEntry $ :code
          quote $ defn sha1-hex (s)
            fn-type $ Fn String $ -> String
            bytes->hex $ sha1-bytes $ string->utf8-bytes s
        'sha1-init-words-loop $ %{} 'CodeEntry $ :code
          quote $ defn sha1-init-words-loop (padded base i acc)
            fn-type $ Fn (List Number) Number Number (List Number)
              -> $ List Number
            if (>= i 16) acc $ let
                off $ + base $ * i 4
                b0 $ byte-at padded off
                b1 $ byte-at padded $ + off 1
                b2 $ byte-at padded $ + off 2
                b3 $ byte-at padded $ + off 3
                word $ + (* b0 16777216)
                  + (* b1 65536)
                    + (* b2 256) b3
              recur padded base (+ i 1) (.append acc word)
        'sha1-pad $ %{} 'CodeEntry $ :code
          quote $ defn sha1-pad (bytes)
            fn-type $ Fn (List Number)
              -> $ List Number
            let
                orig-len $ .len bytes
                bit-len $ * orig-len 8
                with-80 $ .append bytes 128
                r $ u-rem (.len with-80) 64
                pad-count $ if (<= r 56) (- 56 r) (- 120 r)
                padded $ pad-zeros-loop with-80 $ + (.len with-80) pad-count
                hi32 $ floor $ / bit-len 4294967296
                lo32 $ u-rem bit-len 4294967296
              .concat
                .concat padded $ u32->be-bytes hi32
                u32->be-bytes lo32
        'sha1-rounds-loop $ %{} 'CodeEntry $ :code
          quote $ defn sha1-rounds-loop (w i a b c d e)
            fn-type $ Fn (List Number) Number Number Number Number Number Number $ -> (List Number)
            if (>= i 80) ([] a b c d e)
              let
                  f $ cond
                      < i 20
                      u32-or (u32-and b c)
                        u32-and (u32-not b) d
                    (< i 40)
                      u32-xor (u32-xor b c) d
                    (< i 60)
                      u32-or
                        u32-or (u32-and b c) (u32-and b d)
                        u32-and c d
                    true $ u32-xor (u32-xor b c) d
                  k $ cond
                      < i 20
                      , 1518500249
                    (< i 40) 1859775393
                    (< i 60) 2400959708
                    true 3395469782
                  wi $ byte-at w i
                  temp $ u32-mask $ + (u32-rotl5 a)
                    + f $ + e $ + k wi
                recur w (+ i 1) temp a (u32-rotl30 b) c d
        'string->utf8-bytes $ %{} 'CodeEntry $ :code
          quote $ defn string->utf8-bytes (s)
            fn-type $ Fn String $ -> (List Number)
            let
                hex $ buffer->hex $ .to-utf8-bytes s
              hex->bytes-loop hex 0 (.len hex) ([])
        'strip-trailing-slash $ %{} 'CodeEntry $ :code
          quote $ defn strip-trailing-slash (url)
            fn-type $ Fn String $ -> String
            let
                trimmed $ .trim url "| "
              if (.ends-with? trimmed |/)
                recur $ .strip-suffix trimmed |/
                , trimmed
        'u-rem $ %{} 'CodeEntry $ :code
          quote $ defn u-rem (x d)
            fn-type $ Fn Number Number $ -> Number
            - x $ *
              floor $ / x d
              , d
        'u32->be-bytes $ %{} 'CodeEntry $ :code
          quote $ defn u32->be-bytes (u)
            fn-type $ Fn Number $ -> (List Number)
            []
              u-rem
                floor $ / u 16777216
                , 256
              u-rem
                floor $ / u 65536
                , 256
              u-rem
                floor $ / u 256
                , 256
              u-rem u 256
        'u32->i32 $ %{} 'CodeEntry $ :code
          quote $ defn u32->i32 (x)
            fn-type $ Fn Number $ -> Number
            let
                u $ u32-mask x
              if (>= u 2147483648) (- u 4294967296) u
        'u32-add $ %{} 'CodeEntry $ :code
          quote $ defn u32-add (a b)
            fn-type $ Fn Number Number $ -> Number
            u32-mask $ + a b
        'u32-and $ %{} 'CodeEntry $ :code
          quote $ defn u32-and (a b)
            fn-type $ Fn Number Number $ -> Number
            i32->u32 $ bit-and (u32->i32 a) (u32->i32 b)
        'u32-mask $ %{} 'CodeEntry $ :code
          quote $ defn u32-mask (x)
            fn-type $ Fn Number $ -> Number
            u-rem x 4294967296
        'u32-not $ %{} 'CodeEntry $ :code
          quote $ defn u32-not (a)
            fn-type $ Fn Number $ -> Number
            i32->u32 $ bit-not $ u32->i32 a
        'u32-or $ %{} 'CodeEntry $ :code
          quote $ defn u32-or (a b)
            fn-type $ Fn Number Number $ -> Number
            i32->u32 $ bit-or (u32->i32 a) (u32->i32 b)
        'u32-rotl1 $ %{} 'CodeEntry $ :code
          quote $ defn u32-rotl1 (x)
            fn-type $ Fn Number $ -> Number
            +
              * (u-rem x 2147483648) 2
              floor $ / x 2147483648
        'u32-rotl30 $ %{} 'CodeEntry $ :code
          quote $ defn u32-rotl30 (x)
            fn-type $ Fn Number $ -> Number
            +
              * (u-rem x 4) 1073741824
              floor $ / x 4
        'u32-rotl5 $ %{} 'CodeEntry $ :code
          quote $ defn u32-rotl5 (x)
            fn-type $ Fn Number $ -> Number
            +
              * (u-rem x 134217728) 32
              floor $ / x 134217728
        'u32-xor $ %{} 'CodeEntry $ :code
          quote $ defn u32-xor (a b)
            fn-type $ Fn Number Number $ -> Number
            i32->u32 $ bit-xor (u32->i32 a) (u32->i32 b)
        'xor-pad-loop $ %{} 'CodeEntry $ :code
          quote $ defn xor-pad-loop (k-block pad-byte idx acc)
            fn-type $ Fn (List Number) Number Number (List Number)
              -> $ List Number
            if (>= idx 64) acc $ let
                b $ byte-at k-block idx
              recur k-block pad-byte (+ idx 1)
                .append acc $ bit-xor b pad-byte
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.cos $ :require
          calcit.web.auth :refer $ buffer->hex
    'app.wasi.db $ %{} 'FileEntry
      :defs $ {}
        'copyboard-wasi-backend $ %{} 'CodeEntry $ :code
          quote $ defn copyboard-wasi-backend (cfg)
            fn-type $ Fn AppConfig $ -> UnidBackend
            wasi-backend $ with-bearer-token (default-client-config) (:unionid-token cfg)
        'db-create-snippet $ %{} 'CodeEntry $ :code
          quote $ defn db-create-snippet
            backend req-id owner kind content file-name mime-type file-size object-key created-at-ms
            fn-type $ Fn UnidBackend String String String String String String Number String Number
              -> $ Result SnippetRecord UnidError
              :features :io
            let?
                sid $ db-next-id-from-query backend (str req-id |-next-sid) "|from snippets\naggregate { max_id = max id }"
              let
                  s $ SnippetRecord :id sid :owner-username owner :kind kind :content content :file-name file-name :mime-type mime-type :file-size file-size :object-key object-key :created-at-ms created-at-ms
                  q $ with-param
                    query-request (str req-id |-ins-snippet) "|insert snippets $row\nreturning"
                    , |row $ encode-snippet-row s
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert snippets returned no rows"
                    (:some row)
                      match (decode-snippet-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved) (Result :ok saved)
        'db-delete-snippet $ %{} 'CodeEntry $ :code
          quote $ defn db-delete-snippet (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result Bool UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-del-snippet) "|delete snippets\nfilter id == $id && owner_username == $owner\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                Result :ok $ >
                  .len $ :rows resp
                  , 0
        'db-find-user-by-username $ %{} 'CodeEntry $ :code
          quote $ defn db-find-user-by-username (backend req-id username)
            fn-type $ Fn UnidBackend String String
              -> $ Result (Option UserRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-find-user) "|from users\nfilter username == $username\ntake 1"
                  , |username $ unid-text username
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-user-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok u)
                        Result :ok $ Some u
        'db-health $ %{} 'CodeEntry $ :code
          quote $ defn db-health (backend)
            fn-type $ Fn UnidBackend
              -> $ Result HealthStatus UnidError
              :features :io
            health-backend backend
        'db-insert-user $ %{} 'CodeEntry $ :code
          quote $ defn db-insert-user (backend req-id username nickname password-hash created-at-ms)
            fn-type $ Fn UnidBackend String String String String Number
              -> $ Result UserRecord UnidError
              :features :io
            let?
                uid $ db-next-id-from-query backend (str req-id |-next-uid) "|from users\naggregate { max_id = max id }"
              let
                  u $ UserRecord :id uid :username username :nickname nickname :password-hash password-hash :created-at-ms created-at-ms
                  q $ with-param
                    query-request (str req-id |-ins-user) "|insert users $user\nreturning"
                    , |user $ encode-user-row u
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert users returned no rows"
                    (:some row)
                      match (decode-user-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved) (Result :ok saved)
        'db-list-snippets $ %{} 'CodeEntry $ :code
          quote $ defn db-list-snippets (backend req-id owner)
            fn-type $ Fn UnidBackend String String
              -> $ Result (List SnippetRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-list-snippets) "|from snippets\nfilter owner_username == $owner\nsort -created_at_ms"
                  , |owner $ unid-text owner
              match (execute-backend backend q)
                (:err err) (Result :err err)
                (:ok resp)
                  decode-snippet-rows-loop (:rows resp) 0
                    .len $ :rows resp
                    []
        'db-next-id-from-query $ %{} 'CodeEntry $ :code
          quote $ defn db-next-id-from-query (backend req-id query-src)
            fn-type $ Fn UnidBackend String String
              -> $ Result Number UnidError
              :features :io
            let
                q $ query-request req-id query-src
              match (execute-backend backend q)
                (:err err) (Result :err err)
                (:ok resp)
                  match
                    .first $ :rows resp
                    (:none) (Result :ok 1)
                    (:some row)
                      match (decode-opt-int-col row |max_id)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok max-opt)
                          match max-opt
                            (:none) (Result :ok 1)
                            (:some max-val)
                              Result :ok $ + max-val 1
        'decode-err $ %{} 'CodeEntry $ :code
          quote $ defn decode-err (msg)
            fn-type $ Fn String $ -> UnidError
            unid-error |E_DECODE msg
        'decode-snippet-rows-loop $ %{} 'CodeEntry $ :code
          quote $ defn decode-snippet-rows-loop (rows idx n acc)
            fn-type $ Fn
              List $ Map String UnidValue
              , Number Number (List SnippetRecord)
                -> $ Result (List SnippetRecord) UnidError
            if (>= idx n) (Result :ok acc)
              match (.get rows idx)
                (:none) (Result :ok acc)
                (:some row)
                  match (decode-snippet-row row)
                    (:err msg)
                      Result :err $ decode-err msg
                    (:ok s)
                      recur rows (+ idx 1) n $ .append acc s
        'unid-error->api-error $ %{} 'CodeEntry $ :code
          quote $ defn unid-error->api-error (err req-id)
            fn-type $ Fn UnidError String $ -> ApiError
            let
                code $ :code err
                msg $ :message err
                base $ cond
                    or (= code |E_UNIQUE) (= code |E_CONFLICT)
                    conflict-error msg
                  (or (= code |E_VALIDATION) (= code |E_SYNTAX))
                    bad-request msg
                  true $ bad-gateway $ str "|database error (" code "|): " msg
              with-error-request-id base req-id
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.db $ :require
          app.wasi.config :refer $ AppConfig
          app.wasi.domain :refer $ SnippetRecord UserRecord conflict-error decode-opt-int-col decode-snippet-row decode-user-row encode-snippet-row encode-user-row
          calcit.web.http :refer $ ApiError bad-gateway bad-request with-error-request-id
          unionid.client :refer $ UnidBackend execute-backend health-backend wasi-backend
          unionid.protocol :refer $ HealthStatus UnidError query-request unid-error with-param with-params
          unionid.wasi :refer $ default-client-config with-bearer-token
          unionid.wire :refer $ UnidValue unid-int unid-text
    'app.wasi.domain $ %{} 'FileEntry
      :defs $ {}
        'AuthUser $ %{} 'CodeEntry
          :code $ quote $ defstruct AuthUser (:id Number) (:username String) (:nickname String) (:created-at-ms Number)
          :schema $ quote StructDef
        'HealthInfo $ %{} 'CodeEntry
          :code $ quote $ defstruct HealthInfo (:ok Bool) (:service String) (:cos-configured Bool) (:db-ok Bool) (:db-read-only Bool)
          :schema $ quote StructDef
        'PresignInfo $ %{} 'CodeEntry
          :code $ quote $ defstruct PresignInfo (:upload-url String) (:public-url String) (:object-key String) (:content-type String)
          :schema $ quote StructDef
        'SnippetRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct SnippetRecord (:id Number) (:owner-username String) (:kind String) (:content String) (:file-name String) (:mime-type String) (:file-size Number) (:object-key String) (:created-at-ms Number)
          :schema $ quote StructDef
        'UserRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct UserRecord (:id Number) (:username String) (:nickname String) (:password-hash String) (:created-at-ms Number)
          :schema $ quote StructDef
        'conflict-error $ %{} 'CodeEntry $ :code
          quote $ defn conflict-error (msg)
            fn-type $ Fn String $ -> ApiError
            ApiError :status (assert-type 409 UInt16) :code |conflict :message msg :request-id None
        'decode-opt-int-col $ %{} 'CodeEntry $ :code
          quote $ defn decode-opt-int-col (row col)
            fn-type $ Fn (Map String UnidValue) String $ ->
              Result (Option Number) String
            match (row-option row col)
              (:err msg) (Result :err msg)
              (:ok opt-val)
                match opt-val
                  (:none) (Result :ok None)
                  (:some inner)
                    let
                        tmp $ {} $ |v inner
                      match (row-safe-int tmp |v)
                        (:err msg) (Result :err msg)
                        (:ok n)
                          Result :ok $ Some n
        'decode-snippet-row $ %{} 'CodeEntry $ :code
          quote $ defn decode-snippet-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result SnippetRecord String
            let?
                id $ row-safe-int row |id
                owner $ row-text row |owner_username
                kind $ row-text row |kind
                content $ row-text row |content
                file-name $ row-text row |file_name
                mime-type $ row-text row |mime_type
                file-size $ row-safe-int row |file_size
                object-key $ row-text row |object_key
                created-at-ms $ row-safe-int row |created_at_ms
              Result :ok $ SnippetRecord :id id :owner-username owner :kind kind :content content :file-name file-name :mime-type mime-type :file-size file-size :object-key object-key :created-at-ms created-at-ms
        'decode-user-row $ %{} 'CodeEntry $ :code
          quote $ defn decode-user-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result UserRecord String
            let?
                id $ row-safe-int row |id
                username $ row-text row |username
                nickname $ row-text row |nickname
                phc $ row-text row |password_hash
                created-at-ms $ row-safe-int row |created_at_ms
              Result :ok $ UserRecord :id id :username username :nickname nickname :password-hash phc :created-at-ms created-at-ms
        'encode-snippet-row $ %{} 'CodeEntry $ :code
          quote $ defn encode-snippet-row (s)
            fn-type $ Fn SnippetRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id s
              |owner_username $ unid-text $ :owner-username s
              |kind $ unid-text $ :kind s
              |content $ unid-text $ :content s
              |file_name $ unid-text $ :file-name s
              |mime_type $ unid-text $ :mime-type s
              |file_size $ unid-int $ :file-size s
              |object_key $ unid-text $ :object-key s
              |created_at_ms $ unid-int $ :created-at-ms s
        'encode-user-row $ %{} 'CodeEntry $ :code
          quote $ defn encode-user-row (u)
            fn-type $ Fn UserRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id u
              |username $ unid-text $ :username u
              |nickname $ unid-text $ :nickname u
              |password_hash $ unid-text $ :password-hash u
              |created_at_ms $ unid-int $ :created-at-ms u
        'expect-json-object $ %{} 'CodeEntry $ :code
          quote $ defn expect-json-object (v)
            fn-type $ Fn JsonValue $ ->
              Result (Map String JsonValue) String
            match v
              (:object m) (Result :ok m)
              _ $ Result :err "|expected JSON object"
        'has-whitespace-loop $ %{} 'CodeEntry $ :code
          quote $ defn has-whitespace-loop (s idx n)
            fn-type $ Fn String Number Number $ -> Bool
            if (>= idx n) false $ let
                c $ get-char-code $ .slice s idx
                  Some $ + idx 1
              if
                or (= c 32)
                  or (= c 9)
                    or (= c 10) (= c 13)
                , true $ recur s (+ idx 1) n
        'json->auth-user $ %{} 'CodeEntry $ :code
          quote $ defn json->auth-user (doc)
            fn-type $ Fn JsonValue $ -> (Result AuthUser String)
            let?
                obj $ expect-json-object doc
                id $ json-req-number obj |id
                username $ json-req-string obj |username
                nickname $ json-req-string obj |nickname
                created-at-ms $ json-req-number obj |created_at_ms
              Result :ok $ AuthUser :id id :username username :nickname nickname :created-at-ms created-at-ms
        'json->health-info $ %{} 'CodeEntry $ :code
          quote $ defn json->health-info (doc)
            fn-type $ Fn JsonValue $ -> (Result HealthInfo String)
            let?
                obj $ expect-json-object doc
                ok? $ json-req-bool obj |ok
                service $ json-req-string obj |service
                db-obj $ json-req-object obj |db
                db-ok $ json-req-bool db-obj |ok
                db-ro $ json-req-bool db-obj |read_only
              Result :ok $ HealthInfo :ok ok? :service service :cos-configured (json-opt-bool obj |cos_configured false) :db-ok db-ok :db-read-only db-ro
        'json->presign-info $ %{} 'CodeEntry $ :code
          quote $ defn json->presign-info (doc)
            fn-type $ Fn JsonValue $ -> (Result PresignInfo String)
            let?
                obj $ expect-json-object doc
                upload-url $ json-req-string obj |upload_url
                public-url $ json-req-string obj |public_url
                object-key $ json-req-string obj |object_key
                content-type $ json-req-string obj |content_type
              Result :ok $ PresignInfo :upload-url upload-url :public-url public-url :object-key object-key :content-type content-type
        'json->snippet $ %{} 'CodeEntry $ :code
          quote $ defn json->snippet (doc)
            fn-type $ Fn JsonValue $ -> (Result SnippetRecord String)
            let?
                obj $ expect-json-object doc
                id $ json-req-number obj |id
                owner $ json-req-string obj |owner_username
                kind $ json-req-string obj |kind
                content $ json-req-string obj |content
                created-at-ms $ json-req-number obj |created_at_ms
              Result :ok $ SnippetRecord :id id :owner-username owner :kind kind :content content :file-name (json-opt-string obj |file_name |) :mime-type (json-opt-string obj |mime_type |) :file-size (json-opt-number obj |file_size 0) :object-key (json-opt-string obj |object_key |) :created-at-ms created-at-ms
        'json->snippets-loop $ %{} 'CodeEntry $ :code
          quote $ defn json->snippets-loop (arr idx n acc)
            fn-type $ Fn (List JsonValue) Number Number (List SnippetRecord)
              -> $ Result (List SnippetRecord) String
            if (>= idx n) (Result :ok acc)
              match (.get arr idx)
                (:none) (Result :ok acc)
                (:some item)
                  match (json->snippet item)
                    (:err msg) (Result :err msg)
                    (:ok s)
                      recur arr (+ idx 1) n $ .append acc s
        'json-opt-bool $ %{} 'CodeEntry $ :code
          quote $ defn json-opt-bool (obj k fallback)
            fn-type $ Fn (Map String JsonValue) String Bool $ -> Bool
            match (.get obj k)
              (:none) fallback
              (:some v)
                match v
                  (:bool b) b
                  _ fallback
        'json-opt-number $ %{} 'CodeEntry $ :code
          quote $ defn json-opt-number (obj k fallback)
            fn-type $ Fn (Map String JsonValue) String Number $ -> Number
            match (.get obj k)
              (:none) fallback
              (:some v)
                match v
                  (:number n) n
                  _ fallback
        'json-opt-string $ %{} 'CodeEntry $ :code
          quote $ defn json-opt-string (obj k fallback)
            fn-type $ Fn (Map String JsonValue) String String $ -> String
            match (.get obj k)
              (:none) fallback
              (:some v)
                match v
                  (:string s) s
                  _ fallback
        'json-req-array $ %{} 'CodeEntry $ :code
          quote $ defn json-req-array (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (List JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing array field: " k
              (:some v)
                match v
                  (:array xs) (Result :ok xs)
                  _ $ Result :err $ str "|field must be array: " k
        'json-req-bool $ %{} 'CodeEntry $ :code
          quote $ defn json-req-bool (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Bool String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing bool field: " k
              (:some v)
                match v
                  (:bool b) (Result :ok b)
                  _ $ Result :err $ str "|field must be bool: " k
        'json-req-number $ %{} 'CodeEntry $ :code
          quote $ defn json-req-number (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Number String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing number field: " k
              (:some v)
                match v
                  (:number n) (Result :ok n)
                  _ $ Result :err $ str "|field must be number: " k
        'json-req-object $ %{} 'CodeEntry $ :code
          quote $ defn json-req-object (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (Map String JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing object field: " k
              (:some v)
                match v
                  (:object m) (Result :ok m)
                  _ $ Result :err $ str "|field must be object: " k
        'json-req-string $ %{} 'CodeEntry $ :code
          quote $ defn json-req-string (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result String String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing string field: " k
              (:some v)
                match v
                  (:string s) (Result :ok s)
                  _ $ Result :err $ str "|field must be string: " k
        'normalize-username $ %{} 'CodeEntry $ :code
          quote $ defn normalize-username (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
                n $ .len trimmed
              cond
                  < n 2
                  Result :err "|username must be at least 2 characters"
                (> n 32) (Result :err "|username must be at most 32 characters")
                (has-whitespace-loop trimmed 0 n) (Result :err "|username cannot contain whitespace")
                true $ Result :ok trimmed
        'service-unavailable-error $ %{} 'CodeEntry $ :code
          quote $ defn service-unavailable-error (code msg)
            fn-type $ Fn String String $ -> ApiError
            ApiError :status (assert-type 503 UInt16) :code code :message msg :request-id None
        'snippet->json $ %{} 'CodeEntry $ :code
          quote $ defn snippet->json (s)
            fn-type $ Fn SnippetRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id s
              |owner_username $ JsonValue :string $ :owner-username s
              |kind $ JsonValue :string $ :kind s
              |content $ JsonValue :string $ :content s
              |file_name $ JsonValue :string $ :file-name s
              |mime_type $ JsonValue :string $ :mime-type s
              |file_size $ JsonValue :number $ :file-size s
              |object_key $ JsonValue :string $ :object-key s
              |created_at_ms $ JsonValue :number $ :created-at-ms s
        'user->public-json $ %{} 'CodeEntry $ :code
          quote $ defn user->public-json (u)
            fn-type $ Fn UserRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id u
              |username $ JsonValue :string $ :username u
              |nickname $ JsonValue :string $ :nickname u
              |created_at_ms $ JsonValue :number $ :created-at-ms u
        'validate-password $ %{} 'CodeEntry $ :code
          quote $ defn validate-password (raw)
            fn-type $ Fn String $ -> (Result String String)
            if
              < (.len raw) 8
              Result :err "|password must be at least 8 characters"
              Result :ok raw
        'validate-snippet-content $ %{} 'CodeEntry $ :code
          quote $ defn validate-snippet-content (raw)
            fn-type $ Fn String $ -> (Result String String)
            cond
                .empty? $ .trim raw "| "
                Result :err "|content cannot be empty"
              (> (.len raw) 500000)
                Result :err "|content exceeds 500000 characters"
              true $ Result :ok raw
        'validate-snippet-kind $ %{} 'CodeEntry $ :code
          quote $ defn validate-snippet-kind (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
              cond
                  or (.empty? trimmed) (= trimmed |text)
                  Result :ok |text
                (= trimmed |image) (Result :ok |image)
                (= trimmed |file) (Result :ok |file)
                true $ Result :err "|kind must be one of text, image, or file"
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.domain $ :require
          calcit.web.http :refer $ ApiError
          unionid.wire :refer $ UnidValue row-option row-safe-int row-text unid-int unid-record unid-text
    'app.wasi.http $ %{} 'FileEntry
      :defs $ {}
        'app-middlewares $ %{} 'CodeEntry $ :code
          quote $ defn app-middlewares ()
            fn-type $ Fn
              -> $ List $ Fn WebContext
                Fn WebContext (-> HttpResponse) (:features :io)
                -> HttpResponse
                :features :io
              :features :io
            let
                cors-cfg $ CorsConfig :allowed-origins ([] |http://127.0.0.1:8080 |http://localhost:8080 |http://127.0.0.1:5173 |http://localhost:5173) :allowed-methods ([] |GET |POST |PUT |DELETE |OPTIONS) :allowed-headers ([] |Authorization |Content-Type |X-Request-Id) :exposed-headers ([] |X-Request-Id |ETag) :allow-credentials true :max-age-seconds 600
              [] (cors-middleware cors-cfg) security-headers-middleware
        'app-routes $ %{} 'CodeEntry
          :code $ quote $ defn app-routes (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ -> (List Route)
            let
                auth-mw $ bearer-or-cookie-auth-middleware (:jwt-secret cfg) (:session-key cfg) (:cookie-name cfg)
                public-routes $ []
                  Route :method (HttpMethod :get) :pattern |/health :handler $ make-health-handler cfg backend
                  calcit.web.router/client-error-route
                  Route :method (HttpMethod :post) :pattern |/api/auth/register :handler $ make-register-handler cfg backend
                  Route :method (HttpMethod :post) :pattern |/api/auth/login :handler $ make-login-handler cfg backend
                  Route :method (HttpMethod :post) :pattern |/api/auth/logout :handler $ make-logout-handler cfg
                  Route :method (HttpMethod :post) :pattern |/api/auth/qr-exchange :handler $ make-qr-exchange-handler cfg backend
                authed-routes $ wrap-routes ([] auth-mw)
                  []
                    Route :method (HttpMethod :get) :pattern |/api/auth/me :handler $ make-me-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/auth/qr-token :handler $ make-qr-token-handler cfg
                    Route :method (HttpMethod :get) :pattern |/api/snippets :handler $ make-list-snippets-handler cfg backend
                    Route :method (HttpMethod :post) :pattern |/api/snippets :handler $ make-create-snippet-handler cfg backend
                    Route :method (HttpMethod :delete) :pattern |/api/snippets/:id :handler $ make-delete-snippet-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/uploads/presign :handler $ make-presign-upload-handler cfg
              .concat public-routes authed-routes
          :tests $ []
            %{} 'TestEntry (:name |argon2id-and-invite-code-gate)
              :code $ quote $ do
                match (calcit.web.auth/hash-password |super-secret-pass-2026)
                  (:err msg) (raise msg)
                  (:ok phc)
                    do
                      assert= (Result :ok true) (calcit.web.auth/verify-password |super-secret-pass-2026 phc)
                      assert= (Result :ok false) (calcit.web.auth/verify-password |wrong-password phc)
                let
                    cfg-no-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None None None None None None None
                    cfg-with-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |INVITE-2026) None None None None None None
                    alice-row $ {}
                      |id $ unionid.wire/unid-int 1
                      |username $ unionid.wire/unid-text |alice
                      |nickname $ unionid.wire/unid-text |Alice
                      |password_hash $ unionid.wire/unid-text |phc
                      |created_at_ms $ unionid.wire/unid-int 1700000000000
                    store $ -> (unionid.mock/empty-mock-store)
                      unionid.mock/with-mock-rows "|from users\naggregate { max_id = max id }" ([]) ([])
                      unionid.mock/with-mock-rows "|insert users $user\nreturning" ([]) ([] alice-row)
                    backend $ unionid.client/mock-backend store
                    reg-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |INVITE-2026
                        |nickname $ JsonValue :string |Alice
                    bad-invite-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |WRONG-CODE
                    mk-req $ fn (body-str)
                      fn-type $ Fn String $ -> HttpRequest
                      HttpRequest :method (HttpMethod :post) :path |/api/auth/register :headers
                        [] $ calcit.web.http/make-header |content-type |application/json
                        , :body $ HttpBody :text body-str
                    resp-closed $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-no-invite backend (mk-req reg-body)
                    resp-wrong $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req bad-invite-body)
                    resp-ok $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req reg-body)
                  assert= (assert-type 403 UInt16) (:status resp-closed)
                  assert= (assert-type 403 UInt16) (:status resp-wrong)
                  assert= (assert-type 201 UInt16) (:status resp-ok)
              :tags $ #{} :io
            %{} 'TestEntry (:name |strict-two-user-isolation-and-cos-presign)
              :code $ quote $ let
                  cfg-no-cos $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |COPY-KEY) None None None None None None
                  cfg-with-cos $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |COPY-KEY) (Some |AKIDtest) (Some |SECRETtest) (Some |bucket-125) (Some |ap-shanghai) (Some |https://cos-sh.tiye.me) (Some |copyboard/)
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-a
                  p-bob $ calcit.web.auth/AuthPrincipal :subject |bob :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-b
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg-no-cos) p-alice
                  tok-b $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg-no-cos) p-bob
                  alice-snip-row $ {}
                    |id $ unionid.wire/unid-int 10
                    |owner_username $ unionid.wire/unid-text |alice
                    |kind $ unionid.wire/unid-text |text
                    |content $ unionid.wire/unid-text |alice-secret-note
                    |file_name $ unionid.wire/unid-text |
                    |mime_type $ unionid.wire/unid-text |
                    |file_size $ unionid.wire/unid-int 0
                    |object_key $ unionid.wire/unid-text |
                    |created_at_ms $ unionid.wire/unid-int now-ms
                  alice-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from snippets\nfilter owner_username == $owner\nsort -created_at_ms" ([]) ([] alice-snip-row)
                  bob-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from snippets\nfilter owner_username == $owner\nsort -created_at_ms" ([]) ([])
                    unionid.mock/with-mock-rows "|delete snippets\nfilter id == $id && owner_username == $owner\nreturning" ([]) ([])
                  run-req! $ fn (cfg store method path tok body-opt)
                    fn-type $ Fn AppConfig unionid.mock/UnidMockStore HttpMethod String String (Option String) (-> HttpResponse) (:features :io)
                    let
                        hdrs $ [] (calcit.web.http/make-header |content-type |application/json)
                          calcit.web.http/make-header |authorization $ str "|Bearer " tok
                        body $ match body-opt
                          (:none) (HttpBody :empty)
                          (:some s) (HttpBody :text s)
                        req $ HttpRequest :method method :path path :headers hdrs :body body
                      .unwrap $ app.wasi.http/handle-request-with-backend cfg (unionid.client/mock-backend store) req
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  health-no-cos $ run-req! cfg-no-cos alice-store (HttpMethod :get) |/health | None
                  health-no-cos-info $ .unwrap $ app.wasi.domain/json->health-info
                    .unwrap $ json:parse $ body-text health-no-cos
                  health-with-cos $ run-req! cfg-with-cos alice-store (HttpMethod :get) |/health | None
                  health-with-cos-info $ .unwrap $ app.wasi.domain/json->health-info
                    .unwrap $ json:parse $ body-text health-with-cos
                  a-snips-resp $ run-req! cfg-no-cos alice-store (HttpMethod :get) |/api/snippets tok-a None
                  a-snips-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text a-snips-resp
                  a-snips-arr $ .unwrap $ app.wasi.domain/json-req-array a-snips-obj |snippets
                  b-snips-resp $ run-req! cfg-no-cos bob-store (HttpMethod :get) |/api/snippets tok-b None
                  b-snips-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text b-snips-resp
                  b-snips-arr $ .unwrap $ app.wasi.domain/json-req-array b-snips-obj |snippets
                  b-del-a $ run-req! cfg-no-cos bob-store (HttpMethod :delete) |/api/snippets/10 tok-b None
                  presign-body $ Some $ .to-json
                    JsonValue :object $ {}
                      |file_name $ JsonValue :string |shot.png
                      |mime_type $ JsonValue :string |image/png
                      |file_size $ JsonValue :number 1024
                  presign-503 $ run-req! cfg-no-cos alice-store (HttpMethod :post) |/api/uploads/presign tok-a presign-body
                  presign-200 $ run-req! cfg-with-cos alice-store (HttpMethod :post) |/api/uploads/presign tok-a presign-body
                  presign-info $ .unwrap $ app.wasi.domain/json->presign-info
                    .unwrap $ json:parse $ body-text presign-200
                assert= false $ :cos-configured health-no-cos-info
                assert= true $ :cos-configured health-with-cos-info
                assert= (assert-type 200 UInt16) (:status a-snips-resp)
                assert= 1 $ .len a-snips-arr
                assert= 0 $ .len b-snips-arr
                assert= (assert-type 404 UInt16) (:status b-del-a)
                assert= (assert-type 503 UInt16) (:status presign-503)
                assert= (assert-type 200 UInt16) (:status presign-200)
                assert= true $ .starts-with? (:object-key presign-info) |copyboard/alice/
                assert= true $ .starts-with? (:public-url presign-info) |https://cos-sh.tiye.me/copyboard/alice/
              :tags $ #{} :io
            %{} 'TestEntry (:name |private-bucket-snippets-signed-via-http)
              :code $ quote $ let
                  cfg-private $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None (Some |AKID123) (Some |SECRET456) (Some |tiye-cn-1306748783) (Some |ap-shanghai) None (Some |copyboard/)
                  now-ms $ app.wasi.http/now-epoch-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-priv
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg-private) p-alice
                  img-row $ {}
                    |id $ unionid.wire/unid-int 20
                    |owner_username $ unionid.wire/unid-text |alice
                    |kind $ unionid.wire/unid-text |image
                    |content $ unionid.wire/unid-text |https://tiye-cn-1306748783.cos.ap-shanghai.myqcloud.com/copyboard/alice/shot.png
                    |file_name $ unionid.wire/unid-text |shot.png
                    |mime_type $ unionid.wire/unid-text |image/png
                    |file_size $ unionid.wire/unid-int 4096
                    |object_key $ unionid.wire/unid-text |copyboard/alice/shot.png
                    |created_at_ms $ unionid.wire/unid-int now-ms
                  store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from snippets\nfilter owner_username == $owner\nsort -created_at_ms" ([]) ([] img-row)
                  hdrs $ [] (calcit.web.http/make-header |content-type |application/json)
                    calcit.web.http/make-header |authorization $ str "|Bearer " tok-a
                  req $ HttpRequest :method (HttpMethod :get) :path |/api/snippets :headers hdrs :body $ HttpBody :empty
                  resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-private (unionid.client/mock-backend store) req
                  body-str $ match (:body resp)
                    (:text s) s
                    _ |
                  obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse body-str
                  arr $ .unwrap $ app.wasi.domain/json-req-array obj |snippets
                  first-snip $ .unwrap $ app.wasi.domain/json->snippet
                    .unwrap $ .get arr 0
                assert= (assert-type 200 UInt16) (:status resp)
                assert= true $ .includes? (:content first-snip) |?q-sign-algorithm=sha1
                assert= true $ .includes? (:content first-snip) |&q-signature=
              :tags $ #{} :io
            %{} 'TestEntry (:name |qr-login-token-issue-exchange-and-invalid-401)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None None None None None None None
                  now-ms $ app.wasi.http/now-epoch-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-qr
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  alice-row $ {}
                    |id $ unionid.wire/unid-int 1
                    |username $ unionid.wire/unid-text |alice
                    |nickname $ unionid.wire/unid-text |Alice
                    |password_hash $ unionid.wire/unid-text |phc
                    |created_at_ms $ unionid.wire/unid-int 1700000000000
                  store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from users\nfilter username == $username\ntake 1" ([]) ([] alice-row)
                  backend $ unionid.client/mock-backend store
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  req-unauth $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers ([]) :body $ HttpBody :empty
                  resp-unauth $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend req-unauth
                  req-issue $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers
                    [] $ calcit.web.http/make-header |authorization $ str "|Bearer " tok-a
                    , :body $ HttpBody :empty
                  resp-issue $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend req-issue
                  issue-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text resp-issue
                  qr-tok $ .unwrap $ calcit.web.http/json-req-str issue-obj |token
                  exch-body $ .to-json $ JsonValue :object
                    {} $ |token $ JsonValue :string qr-tok
                  req-exch $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                    [] $ calcit.web.http/make-header |content-type |application/json
                    , :body $ HttpBody :text exch-body
                  resp-exch $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend req-exch
                  exch-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text resp-exch
                  exch-user $ .unwrap $ app.wasi.domain/json->auth-user
                    .unwrap $ .get exch-obj |user
                  bad-body $ .to-json $ JsonValue :object
                    {} $ |token $ JsonValue :string |invalid.token
                  req-bad $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                    [] $ calcit.web.http/make-header |content-type |application/json
                    , :body $ HttpBody :text bad-body
                  resp-bad $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend req-bad
                assert= (assert-type 401 UInt16) (:status resp-unauth)
                assert= (assert-type 200 UInt16) (:status resp-issue)
                assert= false $ .empty? qr-tok
                assert= (assert-type 200 UInt16) (:status resp-exch)
                assert= |alice $ :username exch-user
                assert= (assert-type 401 UInt16) (:status resp-bad)
              :tags $ #{} :io
        'handle-request $ %{} 'CodeEntry $ :code
          quote $ defn handle-request (req)
            fn-type $ Fn HttpRequest
              -> $ Result HttpResponse String
              :features :env :io
            match (load-app-config)
              (:err msg)
                Result :ok $ error-response $ internal-error msg
              (:ok cfg)
                handle-request-with-backend cfg (copyboard-wasi-backend cfg) req
        'handle-request-with-backend $ %{} 'CodeEntry $ :code
          quote $ defn handle-request-with-backend (cfg backend req)
            fn-type $ Fn AppConfig UnidBackend HttpRequest
              -> $ Result HttpResponse String
              :features :io
            serve-http (app-middlewares) (app-routes cfg backend) req
        'issue-auth-response $ %{} 'CodeEntry $ :code
          quote $ defn issue-auth-response (cfg ctx status user)
            fn-type $ Fn AppConfig WebContext UInt16 UserRecord
              -> $ Result HttpResponse ApiError
              :features :io
            let
                now-ms $ now-epoch-ms
                principal $ AuthPrincipal :subject (:username user) :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 2592000000) :session-id $ :request-id ctx
              let?
                  jwt $ map-err->api-error
                    sign-jwt-hs256 (:jwt-secret cfg) principal
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|JWT signing error: " msg
                  sealed-sid $ map-err->api-error
                    seal-session (:session-key cfg) (:cookie-name cfg) principal
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|session seal error: " msg
                let
                    cookie-hdr $ set-cookie-header (:cookie-name cfg) sealed-sid $ session-cookie-spec cfg
                    payload $ JsonValue :object $ {}
                      |ok $ JsonValue :bool true
                      |token $ JsonValue :string jwt
                      |user $ user->public-json user
                  Result :ok $ with-header (json-response status payload) (:name cookie-hdr) (:value cookie-hdr)
        'make-create-snippet-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-create-snippet-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 524288
                  obj $ require-json-object doc
                  raw-kind $ json-opt-str obj |kind |text
                  kind $ or-bad-request $ validate-snippet-kind raw-kind
                  raw-content $ json-req-str obj |content
                  content $ or-bad-request $ validate-snippet-content raw-content
                  file-name $ json-opt-str obj |file_name |
                  mime-type $ json-opt-str obj |mime_type |
                  raw-file-size $ json-opt-int obj |file_size 0
                  object-key $ json-opt-str obj |object_key |
                let
                    file-size $ if (< raw-file-size 0) 0 raw-file-size
                    now-ms $ now-epoch-ms
                  let?
                      saved $ unid-res (:request-id ctx)
                        db-create-snippet backend (:request-id ctx) (:subject principal) kind content file-name mime-type file-size object-key now-ms
                    Result :ok $ created-json $ JsonValue :object
                      {}
                        |ok $ JsonValue :bool true
                        |snippet $ snippet->json $ resolve-snippet-url cfg saved now-ms
        'make-delete-snippet-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-delete-snippet-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  sid $ or-bad-request $ parse-route-id ctx
                  deleted? $ unid-res (:request-id ctx)
                    db-delete-snippet backend (:request-id ctx) sid $ :subject principal
                if deleted?
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |deleted_id $ JsonValue :number sid
                  Result :err $ not-found "|snippet not found"
        'make-health-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-health-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  st $ unid-res (:request-id ctx) (db-health backend)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool $ :ok st
                    |service $ JsonValue :string |copyboard
                    |cos_configured $ JsonValue :bool $ cos-configured? cfg
                    |db $ JsonValue :object $ {}
                      |ok $ JsonValue :bool $ :ok st
                      |read_only $ JsonValue :bool $ :read-only st
        'make-list-snippets-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-list-snippets-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  items $ unid-res (:request-id ctx)
                    db-list-snippets backend (:request-id ctx) (:subject principal)
                let
                    now-ms $ now-epoch-ms
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |snippets $ JsonValue :array $ .map items
                        fn (s)
                          fn-type $ Fn SnippetRecord $ -> JsonValue
                          snippet->json $ resolve-snippet-url cfg s now-ms
        'make-login-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-login-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  raw-username $ json-req-str obj |username
                  username $ or-bad-request $ normalize-username raw-username
                  password $ json-req-str obj |password
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) username
                  user $ option-or-err user-opt $ unauthorized "|invalid username or password"
                  valid? $ map-err->api-error
                    verify-password password $ :password-hash user
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|password verification error: " msg
                  _ $ if valid? (Result :ok &unit)
                    Result :err $ unauthorized "|invalid username or password"
                issue-auth-response cfg ctx (assert-type 200 UInt16) user
        'make-logout-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-logout-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            fn (ctx)
              fn-type $ Fn WebContext (-> HttpResponse) (:features :io)
              let
                  clr-hdr $ clear-cookie-header (:cookie-name cfg) (session-cookie-spec cfg)
                  body $ JsonValue :object $ {}
                    |ok $ JsonValue :bool true
                    |request_id $ JsonValue :string $ :request-id ctx
                with-header (ok-json body) (:name clr-hdr) (:value clr-hdr)
        'make-me-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-me-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) (:subject principal)
                  user $ option-or-err user-opt $ unauthorized "|user not found"
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |user $ user->public-json user
        'make-presign-upload-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-presign-upload-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  not-configured-err $ service-unavailable-error |cos_not_configured "|尚未配置腾讯云 COS 密钥，请先填写 /Users/chenyong/services-ja/secrets/cos-upload.env 并执行 ctl sync-cos"
                let?
                    secret-id $ option-or-err (:cos-secret-id cfg) not-configured-err
                    secret-key $ option-or-err (:cos-secret-key cfg) not-configured-err
                    bucket $ option-or-err (:cos-bucket cfg) not-configured-err
                    doc $ read-json-body (:request ctx) 16384
                    obj $ require-json-object doc
                    raw-name $ json-req-str obj |file_name
                    _ $ if
                      .empty? $ .trim raw-name "| "
                      Result :err $ bad-request "|file_name cannot be empty"
                      Result :ok &unit
                    raw-mime $ json-opt-str obj |mime_type |application/octet-stream
                    rand-buf $ map-err->api-error (secure-random-bytes 6)
                      fn (msg)
                        fn-type $ Fn String $ -> ApiError
                        internal-error $ str "|random error: " msg
                  let
                      content-type $ if
                        .empty? $ .trim raw-mime "| "
                        , |application/octet-stream $ .trim raw-mime "| "
                      rand-hex $ buffer->hex rand-buf
                      signed $ presign-put-url secret-id secret-key bucket (:cos-region cfg) (:cos-public-base-url cfg) (:cos-prefix cfg) (:subject principal) (now-epoch-ms) rand-hex raw-name content-type 600
                    Result :ok $ ok-json $ JsonValue :object
                      {}
                        |ok $ JsonValue :bool true
                        |upload_url $ JsonValue :string $ :upload-url signed
                        |public_url $ JsonValue :string $ :public-url signed
                        |object_key $ JsonValue :string $ :object-key signed
                        |content_type $ JsonValue :string $ :content-type signed
        'make-qr-exchange-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-qr-exchange-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  token $ json-req-str obj |token
                  username $ map-err->api-error
                    verify-qr-login-token (:session-key cfg) token $ now-epoch-ms
                    fn (_msg)
                      fn-type $ Fn String $ -> ApiError
                      unauthorized "|invalid or expired QR login token"
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) username
                  user $ option-or-err user-opt $ unauthorized "|user not found"
                issue-auth-response cfg ctx (assert-type 200 UInt16) user
        'make-qr-token-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-qr-token-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  now-ms $ now-epoch-ms
                  ttl-ms 120000
                let?
                    token $ map-err->api-error
                      issue-qr-login-token (:session-key cfg) (:subject principal) now-ms ttl-ms
                      fn (msg)
                        fn-type $ Fn String $ -> ApiError
                        internal-error $ str "|QR login token issue error: " msg
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |token $ JsonValue :string token
                      |expires_in_ms $ JsonValue :number ttl-ms
                      |expires_at_ms $ JsonValue :number $ + now-ms ttl-ms
        'make-register-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-register-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  expected-invite $ option-or-err (:invite-code cfg)
                    forbidden "|registration is closed: APP_INVITE_CODE is not configured"
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  provided-invite $ map-err->api-error (json-req-str obj |invite_code)
                    fn (_)
                      fn-type $ Fn ApiError $ -> ApiError
                      forbidden "|invite_code is required"
                  _ $ if (verify-shared-secret expected-invite provided-invite) (Result :ok &unit)
                    Result :err $ forbidden "|invalid invite_code"
                  raw-username $ json-req-str obj |username
                  username $ or-bad-request $ normalize-username raw-username
                  raw-password $ json-req-str obj |password
                  password $ or-bad-request $ validate-password raw-password
                  raw-nick-str $ json-opt-str obj |nickname |
                let
                    raw-nick $ .trim raw-nick-str "| "
                    nickname $ if (.empty? raw-nick) username raw-nick
                  let?
                      phc $ map-err->api-error (hash-password password)
                        fn (msg)
                          fn-type $ Fn String $ -> ApiError
                          internal-error $ str "|Argon2id error: " msg
                      saved-user $ unid-res (:request-id ctx)
                        db-insert-user backend (:request-id ctx) username nickname phc $ now-epoch-ms
                    issue-auth-response cfg ctx (assert-type 201 UInt16) saved-user
        'now-epoch-ms $ %{} 'CodeEntry $ :code
          quote $ defn now-epoch-ms ()
            fn-type $ Fn (-> Number) (:features :io)
            floor $ unix-time-ms
        'parse-route-id $ %{} 'CodeEntry $ :code
          quote $ defn parse-route-id (ctx)
            fn-type $ Fn WebContext $ -> (Result Number String)
            match (route-param ctx |id)
              (:none) (Result :err "|missing ':id' route parameter")
              (:some raw-id)
                match (parse-strict-int raw-id)
                  (:err msg)
                    Result :err $ str "|invalid id: " msg
                  (:ok n)
                    if (< n 1) (Result :err "|id must be a positive integer") (Result :ok n)
        'reload! $ %{} 'CodeEntry $ :code
          quote $ defn reload! ()
            fn-type $ Fn $ -> Unit
            , &unit
        'resolve-snippet-url $ %{} 'CodeEntry
          :code $ quote $ defn resolve-snippet-url (cfg s now-ms)
            fn-type $ Fn AppConfig SnippetRecord Number $ -> SnippetRecord
            if
              or
                .empty? $ :object-key s
                not $ cos-configured? cfg
              , s $ match (:cos-public-base-url cfg)
                (:some _) s
                (:none)
                  match (:cos-secret-id cfg)
                    (:none) s
                    (:some secret-id)
                      match (:cos-secret-key cfg)
                        (:none) s
                        (:some secret-key)
                          match (:cos-bucket cfg)
                            (:none) s
                            (:some bucket)
                              let
                                  signed-url $ presign-get-url secret-id secret-key bucket (:cos-region cfg) (:object-key s)
                                    floor $ / now-ms 1000
                                    , 86400
                                SnippetRecord :id (:id s) :owner-username (:owner-username s) :kind (:kind s) :content signed-url :file-name (:file-name s) :mime-type (:mime-type s) :file-size (:file-size s) :object-key (:object-key s) :created-at-ms $ :created-at-ms s
          :tests $ [] $ %{} 'TestEntry (:name |resolve-snippet-url-signs-private-bucket)
            :code $ quote $ let
                cfg-private $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None (Some |AKID123) (Some |SECRET456) (Some |tiye-cn-1306748783) (Some |ap-shanghai) None (Some |copyboard/)
                cfg-public $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None (Some |AKID123) (Some |SECRET456) (Some |tiye-cn-1306748783) (Some |ap-shanghai) (Some |https://cos-sh.tiye.me) (Some |copyboard/)
                img-snip $ app.wasi.domain/SnippetRecord :id 1 :owner-username |alice :kind |image :content |https://tiye-cn-1306748783.cos.ap-shanghai.myqcloud.com/copyboard/alice/1700000000000-a1b2c3-shot.png :file-name |shot.png :mime-type |image/png :file-size 2048 :object-key |copyboard/alice/1700000000000-a1b2c3-shot.png :created-at-ms 1700000000000
                txt-snip $ app.wasi.domain/SnippetRecord :id 2 :owner-username |alice :kind |text :content |hello-world :file-name | :mime-type | :file-size 0 :object-key | :created-at-ms 1700000000000
                signed-img $ app.wasi.http/resolve-snippet-url cfg-private img-snip 1700000000000
                public-img $ app.wasi.http/resolve-snippet-url cfg-public img-snip 1700000000000
                kept-txt $ app.wasi.http/resolve-snippet-url cfg-private txt-snip 1700000000000
              assert= true $ .starts-with? (:content signed-img) |https://tiye-cn-1306748783.cos.ap-shanghai.myqcloud.com/copyboard/alice/1700000000000-a1b2c3-shot.png?q-sign-algorithm=sha1
              assert= true $ .includes? (:content signed-img) |q-header-list=host
              assert= true $ .includes? (:content signed-img) |q-signature=
              assert= (:content img-snip) (:content public-img)
              assert= |hello-world $ :content kept-txt
            :tags $ #{} :pure
        'session-cookie-spec $ %{} 'CodeEntry $ :code
          quote $ defn session-cookie-spec (cfg)
            fn-type $ Fn AppConfig $ -> CookieSpec
            CookieSpec :path |/ :max-age (Some 2592000) :http-only true :secure
              not $ :dev-mode cfg
              , :same-site $ SameSite :lax
        'unid-res $ %{} 'CodeEntry
          :code $ quote $ defn unid-res (req-id res)
            map-err->api-error res $ fn (err)
              fn-type $ Fn UnidError $ -> ApiError
              unid-error->api-error err req-id
          :schema $ quote $ Fn String (Result T UnidError)
            -> $ Result T ApiError
            :generics T
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.http $ :require
          app.wasi.config :refer $ AppConfig cos-configured? load-app-config
          app.wasi.cos :refer $ presign-get-url presign-put-url
          app.wasi.db :refer $ copyboard-wasi-backend db-create-snippet db-delete-snippet db-find-user-by-username db-health db-insert-user db-list-snippets unid-error->api-error
          app.wasi.domain :refer $ SnippetRecord UserRecord normalize-username service-unavailable-error snippet->json user->public-json validate-password validate-snippet-content validate-snippet-kind
          calcit.web.auth :refer $ AuthPrincipal buffer->hex hash-password issue-qr-login-token seal-session sign-jwt-hs256 verify-password verify-qr-login-token verify-shared-secret
          calcit.web.http :refer $ ApiError CookieSpec SameSite bad-request clear-cookie-header created-json error-response forbidden internal-error json-opt-int json-opt-str json-req-str json-response map-err->api-error not-found ok-json option-or-err or-bad-request parse-strict-int read-json-body require-json-object set-cookie-header unauthorized with-header
          calcit.web.router :refer $ CorsConfig Route WebContext authed-handler bearer-or-cookie-auth-middleware cors-middleware result-handler route-param security-headers-middleware serve-http wrap-routes
          unionid.client :refer $ UnidBackend
          unionid.protocol :refer $ UnidError
    'app.wasi.web $ %{} 'FileEntry
      :defs $ {}
        '*paste-bound? $ %{} 'CodeEntry
          :code $ quote $ defref *paste-bound? false
          :schema $ quote $ Ref Bool
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store (initial-store)
          :schema $ quote $ Ref AppStore
        'bootstrap-session! $ %{} 'CodeEntry $ :code
          quote $ defn bootstrap-session! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            load-health!
            fetch-me! $ fn (res)
              fn-type $ Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg)
                  do
                    reset! *store $ -> @*store (assoc :checking-auth false) (assoc :error-msg msg)
                    render-app!
                    , &unit
                (:ok user-opt)
                  match user-opt
                    (:none)
                      do
                        reset! *store $ -> @*store (assoc :checking-auth false) (assoc :user None)
                        render-app!
                        , &unit
                    (:some u) (on-authenticated! u)
        'dispatch! $ %{} 'CodeEntry $ :code
          quote $ defn dispatch! (op)
            fn-type $ Fn WebOp (-> Unit) (:features :io :js-ffi :state)
            match op
              (:submit-auth) (handle-submit-auth!)
              (:logout) (handle-logout!)
              (:submit-text-snippet) (handle-submit-text!)
              (:upload-file f) (handle-upload-file! f)
              (:copy-text text)
                do (copy-text! text)
                  reset! *store $ -> @*store (assoc :notice-msg "|已复制到剪贴板") (assoc :error-msg |)
                  render-app!
                  , &unit
              (:delete-snippet id) (handle-delete-snippet! id)
              (:refresh-snippets) (load-snippets!)
              _ $ do
                reset! *store $ apply-draft-op @*store op
                render-app!
                , &unit
            , &unit
        'handle-delete-snippet! $ %{} 'CodeEntry $ :code
          quote $ defn handle-delete-snippet! (id)
            fn-type $ Fn Number (-> Unit) (:features :io :js-ffi :state)
            delete-snippet! id $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ assoc @*store :notice-msg "|已删除片段"
                    render-app!
                    load-snippets!
        'handle-logout! $ %{} 'CodeEntry $ :code
          quote $ defn handle-logout! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            submit-logout! $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> (initial-store) (assoc :checking-auth false)
                      assoc :health $ :health @*store
                    render-app!
                    , &unit
        'handle-submit-auth! $ %{} 'CodeEntry $ :code
          quote $ defn handle-submit-auth! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
              reset! *store $ -> s (assoc :submitting true) (assoc :error-msg |) (assoc :notice-msg |)
              render-app!
              submit-auth! (:auth-mode s) (:auth-username s) (:auth-password s) (:auth-invite s) (:auth-nickname s)
                fn (res)
                  fn-type $ Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
                  match res
                    (:err msg) (set-error! msg)
                    (:ok u) (on-authenticated! u)
        'handle-submit-text! $ %{} 'CodeEntry $ :code
          quote $ defn handle-submit-text! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
                text $ :draft-text s
              if
                .empty? $ .trim text "| "
                , &unit $ do
                  reset! *store $ -> s (assoc :submitting true) (assoc :error-msg |) (assoc :notice-msg |)
                  render-app!
                  create-snippet! |text text | |text/plain (.len text) | $ fn (res)
                    fn-type $ Fn (Result SnippetRecord String) (-> Unit) (:features :io :js-ffi :state)
                    match res
                      (:err msg) (set-error! msg)
                      (:ok saved)
                        do
                          reset! *store $ -> @*store (assoc :submitting false) (assoc :draft-text |) (assoc :notice-msg "|已保存文本片段")
                            assoc :snippets $ .prepend (:snippets @*store) saved
                          render-app!
                          , &unit
        'handle-upload-file! $ %{} 'CodeEntry $ :code
          quote $ defn handle-upload-file! (file)
            fn-type $ Fn FileHost (-> Unit) (:features :io :js-ffi :state)
            match (:user @*store)
              (:none) &unit
              (:some _)
                let
                    raw-name $ file.:name
                    raw-mime $ file.:type
                    file-size $ file.:size
                    file-name $ if (.empty? raw-name) |pasted-file raw-name
                    mime-type $ if (.empty? raw-mime) |application/octet-stream raw-mime
                    kind $ if (.starts-with? mime-type |image/) |image |file
                  reset! *store $ -> @*store (assoc :uploading true)
                    assoc :upload-status $ str "|正在申请上传签名：" file-name
                    assoc :error-msg |
                    assoc :notice-msg |
                  render-app!
                  request-presign! file-name mime-type file-size $ fn (presign-res)
                    fn-type $ Fn (Result PresignInfo String) (-> Unit) (:features :io :js-ffi :state)
                    match presign-res
                      (:err msg) (set-error! msg)
                      (:ok info)
                        do
                          reset! *store $ assoc @*store :upload-status $ str "|正在直传到腾讯云 COS：" file-name
                          render-app!
                          upload-blob-put! (:upload-url info) (:content-type info) file $ fn (put-res)
                            fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
                            match put-res
                              (:err msg) (set-error! msg)
                              (:ok _)
                                create-snippet! kind (:public-url info) file-name (:content-type info) file-size (:object-key info)
                                  fn (save-res)
                                    fn-type $ Fn (Result SnippetRecord String) (-> Unit) (:features :io :js-ffi :state)
                                    match save-res
                                      (:err msg) (set-error! msg)
                                      (:ok saved)
                                        do
                                          reset! *store $ -> @*store (assoc :uploading false) (assoc :upload-status |)
                                            assoc :notice-msg $ str "|已上传并保存：" file-name
                                            assoc :snippets $ .prepend (:snippets @*store) saved
                                          render-app!
                                          , &unit
        'load-health! $ %{} 'CodeEntry $ :code
          quote $ defn load-health! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-health! $ fn (res)
              fn-type $ Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:ok h)
                  do
                    reset! *store $ assoc @*store :health $ Some h
                    render-app!
                    , &unit
                (:err _) &unit
        'load-snippets! $ %{} 'CodeEntry $ :code
          quote $ defn load-snippets! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-snippets! $ fn (res)
              fn-type $ Fn
                Result (List SnippetRecord) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg) (set-error! msg)
                (:ok items)
                  do
                    reset! *store $ assoc @*store :snippets items
                    render-app!
                    , &unit
        'main! $ %{} 'CodeEntry $ :code
          quote $ defn main! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            if (not @*paste-bound?)
              do (reset! *paste-bound? true)
                register-paste-file-listener! $ fn (f)
                  fn-type $ Fn FileHost (-> Unit) (:features :io :js-ffi :state)
                  handle-upload-file! f
            render-app!
            bootstrap-session!
        'mount-target $ %{} 'CodeEntry $ :code
          quote $ defn mount-target ()
            fn-type $ Fn (-> DomElement) (:features :js-ffi)
            .unwrap $ query-selector |#app
        'on-authenticated! $ %{} 'CodeEntry $ :code
          quote $ defn on-authenticated! (user)
            fn-type $ Fn AuthUser (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store
              assoc :user $ Some user
              assoc :checking-auth false
              assoc :submitting false
              assoc :auth-password |
              assoc :error-msg |
              assoc :notice-msg |
            render-app!
            load-snippets!
            , &unit
        'reload! $ %{} 'CodeEntry $ :code
          quote $ defn reload! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            clear-cache!
            render-app!
        'render-app! $ %{} 'CodeEntry $ :code
          quote $ defn render-app! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            render-with! (mount-target)
              fn () $ comp-app @*store
              , dispatch!
            , &unit
        'set-error! $ %{} 'CodeEntry $ :code
          quote $ defn set-error! (msg)
            fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :error-msg msg) (assoc :submitting false) (assoc :uploading false) (assoc :upload-status |)
            render-app!
            , &unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web $ :require
          app.wasi.domain :refer $ AuthUser HealthInfo PresignInfo SnippetRecord
          app.wasi.web-api :refer $ copy-text! create-snippet! delete-snippet! fetch-health! fetch-me! fetch-snippets! register-paste-file-listener! request-presign! submit-auth! submit-logout! upload-blob-put!
          app.wasi.web-types :refer $ AppStore WebOp apply-draft-op initial-store
          app.wasi.web-ui :refer $ comp-app
          js-ffi.browser :refer $ FileHost
          respo.core :refer $ clear-cache! render-with!
          respo.dom :refer $ DomElement
          respo.ffi.browser :refer $ query-selector
    'app.wasi.web-api $ %{} 'FileEntry
      :defs $ {}
        'ClipboardDataHost $ %{} 'CodeEntry
          :code $ quote $ deftrait ClipboardDataHost
            :files $ JsNullish browser/FileListHost
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {}
          :schema $ quote Trait
        'ClipboardEventHost $ %{} 'CodeEntry
          :code $ quote $ deftrait ClipboardEventHost
            :clipboard-data $ JsNullish ClipboardDataHost
            .prevent-default! $ Fn ClipboardEventHost (-> Unit) (:features :js-ffi)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:clipboard-data |clipboardData) (:prevent-default! |preventDefault)
          :schema $ quote Trait
        'FileInputHost $ %{} 'CodeEntry
          :code $ quote $ deftrait FileInputHost
            :files $ JsNullish browser/FileListHost
            :value 'String
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {}
          :schema $ quote Trait
        'QrLoginWindowHost $ %{} 'CodeEntry
          :code $ quote $ deftrait QrLoginWindowHost
            .show-qr-login! $ Fn QrLoginWindowHost (-> Unit) (:features :js-ffi)
            .scan-qr-login! $ Fn QrLoginWindowHost (-> Unit) (:features :js-ffi)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:scan-qr-login! |__topixScanQrLogin) (:show-qr-login! |__topixShowQrLogin)
          :schema $ quote Trait
        'copy-text! $ %{} 'CodeEntry $ :code
          quote $ defn copy-text! (text)
            fn-type $ Fn String (-> Unit) (:features :js-ffi)
            browser/clipboard-write-text! text
        'create-snippet! $ %{} 'CodeEntry $ :code
          quote $ defn create-snippet! (kind content file-name mime-type file-size object-key on-done!)
            fn-type $ Fn String String String String Number String
              Fn (Result SnippetRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |kind $ JsonValue :string kind
                  |content $ JsonValue :string content
                  |file_name $ JsonValue :string file-name
                  |mime_type $ JsonValue :string mime-type
                  |file_size $ JsonValue :number file-size
                  |object_key $ JsonValue :string object-key
              ajax/post-json! |/api/snippets payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |snippet)
                        (:none) (Result :err "|missing snippet in response")
                        (:some s-doc) (json->snippet s-doc)
        'delete-snippet! $ %{} 'CodeEntry $ :code
          quote $ defn delete-snippet! (id on-done!)
            fn-type $ Fn Number
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/delete-json! (str |/api/snippets/ id)
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
        'extract-first-input-file $ %{} 'CodeEntry $ :code
          quote $ defn extract-first-input-file (raw-target)
            fn-type $ Fn (JsNullish DomElement)
              -> $ Option browser/FileHost
              :features :js-ffi
            match (js-nullish->option raw-target)
              (:none) None
              (:some target-obj)
                let
                    inp $ js-cast target-obj 'app.wasi.web-api/FileInputHost
                  match
                    js-nullish->option $ inp.:files
                    (:none) None
                    (:some file-list)
                      if
                        > (file-list.:length) 0
                        js-nullish->option $ file-list .item 0
                        , None
        'fetch-health! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-health! (on-done!)
            fn-type $ Fn
              Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/health $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc) (json->health-info doc)
        'fetch-me! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-me! (on-done!)
            fn-type $ Fn
              Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/auth/me $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  if
                    = (:status err) 401
                    Result :ok None
                    Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                    match (.get obj |user)
                      (:none) (Result :err "|missing user in /api/auth/me")
                      (:some u-doc)
                        let?
                            u $ json->auth-user u-doc
                          Result :ok $ Some u
        'fetch-snippets! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-snippets! (on-done!)
            fn-type $ Fn
              Fn
                Result (List SnippetRecord) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/snippets $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                      arr $ json-req-array obj |snippets
                    json->snippets-loop arr 0 (.len arr) ([])
        'register-paste-file-listener! $ %{} 'CodeEntry $ :code
          quote $ defn register-paste-file-listener! (on-file!)
            fn-type $ Fn
              Fn browser/FileHost (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            browser/add-event-listener! |paste $ fn (ev)
              fn-type $ Fn browser/EventHost (-> Unit) (:features :io :js-ffi :state)
              let
                  cev $ js-cast ev 'app.wasi.web-api/ClipboardEventHost
                match
                  js-nullish->option $ cev.:clipboard-data
                  (:none) &unit
                  (:some cdata)
                    match
                      js-nullish->option $ cdata.:files
                      (:none) &unit
                      (:some flist)
                        if
                          > (flist.:length) 0
                          match
                            js-nullish->option $ flist .item 0
                            (:none) &unit
                            (:some f)
                              do (cev .prevent-default!) (on-file! f)
                          , &unit
        'request-presign! $ %{} 'CodeEntry $ :code
          quote $ defn request-presign! (file-name mime-type file-size on-done!)
            fn-type $ Fn String String Number
              Fn (Result PresignInfo String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |file_name $ JsonValue :string file-name
                  |mime_type $ JsonValue :string mime-type
                  |file_size $ JsonValue :number file-size
              ajax/post-json! |/api/uploads/presign payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc) (json->presign-info doc)
        'scan-qr-login! $ %{} 'CodeEntry $ :code
          quote $ defn scan-qr-login! ()
            fn-type $ Fn (-> Unit) (:features :js-ffi)
            let
                w $ js-cast (browser/window-host) 'app.wasi.web-api/QrLoginWindowHost
              w .scan-qr-login!
        'show-qr-login! $ %{} 'CodeEntry $ :code
          quote $ defn show-qr-login! ()
            fn-type $ Fn (-> Unit) (:features :js-ffi)
            let
                w $ js-cast (browser/window-host) 'app.wasi.web-api/QrLoginWindowHost
              w .show-qr-login!
        'submit-auth! $ %{} 'CodeEntry $ :code
          quote $ defn submit-auth! (mode username password invite-code nickname on-done!)
            fn-type $ Fn AuthMode String String String String
              Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                url $ match mode
                  (:login) |/api/auth/login
                  (:register) |/api/auth/register
                payload $ match mode
                  (:login)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                  (:register)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                      |invite_code $ JsonValue :string invite-code
                      |nickname $ JsonValue :string nickname
              ajax/post-json! url payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |user)
                        (:none) (Result :err "|missing user in auth response")
                        (:some u-doc) (json->auth-user u-doc)
        'submit-logout! $ %{} 'CodeEntry $ :code
          quote $ defn submit-logout! (on-done!)
            fn-type $ Fn
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/post-json! |/api/auth/logout
              JsonValue :object $ {}
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
        'upload-blob-put! $ %{} 'CodeEntry $ :code
          quote $ defn upload-blob-put! (upload-url mime-type file on-done!)
            fn-type $ Fn String String browser/FileHost
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                headers-host $ shared/headers-create
                _ $ shared/headers-set! headers-host |Content-Type mime-type
                fail! $ fn (raw-err)
                  fn-type $ Fn (JsNullish JsObject) (-> Unit) (:features :io :js-ffi :state)
                  let
                      js-err $ shared/normalize-error raw-err
                    on-done! $ Result :err $ str "|COS 上传网络失败: " (:message js-err)
                fetch-result $ try-js $ js/fetch upload-url
                  js-object (:method |PUT) (:headers headers-host) (:body file)
              match fetch-result
                (:err err)
                  let
                      js-err $ shared/normalize-error err
                    on-done! $ Result :err $ str "|COS 上传请求失败: " (:message js-err)
                (:ok raw-promise)
                  let
                      p $ js-cast (js/Promise.resolve raw-promise) 'js-ffi.ajax/AjaxPromiseHost
                    p .then-observe!
                      fn (raw-resp)
                        fn-type $ Fn (JsNullish JsObject) (-> Unit) (:features :io :js-ffi :state)
                        match
                          try-js $ let
                              resp $ shared/response-host raw-resp
                              ok? $ resp.:ok?
                              status $ resp.:status
                            if ok?
                              on-done! $ Result :ok &unit
                              on-done! $ Result :err $ str "|COS 上传失败 (HTTP " status "|)"
                          (:ok _) &unit
                          (:err resp-err)
                            let
                                js-err $ shared/normalize-error resp-err
                              on-done! $ Result :err $ str "|COS 响应解析失败: " (:message js-err)
                      , fail!
                    , &unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-api $ :require (js-ffi.ajax :as ajax) (js-ffi.browser :as browser) (js-ffi.shared :as shared)
          app.wasi.domain :refer $ AuthUser HealthInfo PresignInfo SnippetRecord expect-json-object json->auth-user json->health-info json->presign-info json->snippet json->snippets-loop json-req-array
          app.wasi.web-types :refer $ AuthMode
          respo.dom :refer $ DomElement
    'app.wasi.web-types $ %{} 'FileEntry
      :defs $ {}
        'AppStore $ %{} 'CodeEntry
          :code $ quote $ defstruct AppStore (:tab TabKind) (:auth-mode AuthMode) (:checking-auth Bool) (:submitting Bool) (:uploading Bool) (:upload-status String) (:error-msg String) (:notice-msg String)
            :user $ Option AuthUser
            :health $ Option HealthInfo
            :snippets $ List SnippetRecord
            :search-query String
            :search-open Bool
            :filter-kind FilterKind
            :auth-username String
            :auth-password String
            :auth-invite String
            :auth-nickname String
            :draft-text String
          :schema $ quote StructDef
        'AuthMode $ %{} 'CodeEntry
          :code $ quote $ defenum AuthMode (:login) (:register)
          :schema $ quote EnumDef
        'FilterKind $ %{} 'CodeEntry
          :code $ quote $ defenum FilterKind (:all) (:text) (:image) (:file)
          :schema $ quote EnumDef
        'TabKind $ %{} 'CodeEntry
          :code $ quote $ defenum TabKind (:board) (:account)
          :schema $ quote EnumDef
        'WebOp $ %{} 'CodeEntry
          :code $ quote $ defenum WebOp (:set-tab TabKind) (:set-auth-mode AuthMode) (:set-auth-username String) (:set-auth-password String) (:set-auth-invite String) (:set-auth-nickname String) (:submit-auth) (:logout) (:set-draft-text String) (:submit-text-snippet) (:upload-file FileHost) (:copy-text String) (:delete-snippet Number) (:set-search-query String) (:toggle-search) (:set-filter-kind FilterKind) (:refresh-snippets) (:clear-messages)
          :schema $ quote EnumDef
        'apply-draft-op $ %{} 'CodeEntry $ :code
          quote $ defn apply-draft-op (store op)
            fn-type $ Fn AppStore WebOp $ -> AppStore
            match op
              (:set-tab t)
                -> store (assoc :tab t) (assoc :error-msg |) (assoc :notice-msg |)
              (:set-auth-mode m)
                -> store (assoc :auth-mode m) (assoc :error-msg |) (assoc :notice-msg |)
              (:set-auth-username v) (assoc store :auth-username v)
              (:set-auth-password v) (assoc store :auth-password v)
              (:set-auth-invite v) (assoc store :auth-invite v)
              (:set-auth-nickname v) (assoc store :auth-nickname v)
              (:set-draft-text v) (assoc store :draft-text v)
              (:set-search-query v) (assoc store :search-query v)
              (:toggle-search)
                if (:search-open store)
                  -> store (assoc :search-open false) (assoc :search-query |)
                  assoc store :search-open true
              (:set-filter-kind fk) (assoc store :filter-kind fk)
              (:clear-messages)
                -> store (assoc :error-msg |) (assoc :notice-msg |)
              _ store
        'initial-store $ %{} 'CodeEntry $ :code
          quote $ defn initial-store ()
            fn-type $ Fn $ -> AppStore
            AppStore :tab (TabKind :board) :auth-mode (AuthMode :login) :checking-auth true :submitting false :uploading false :upload-status | :error-msg | :notice-msg | :user None :health None :snippets ([]) :search-query | :search-open false :filter-kind (FilterKind :all) :auth-username | :auth-password | :auth-invite | :auth-nickname | :draft-text |
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-types $ :require
          app.wasi.domain :refer $ AuthUser HealthInfo SnippetRecord
          js-ffi.browser :refer $ FileHost
    'app.wasi.web-ui $ %{} 'FileEntry
      :defs $ {}
        'build-snippet-cards-loop $ %{} 'CodeEntry $ :code
          quote $ defn build-snippet-cards-loop (items idx n acc)
            fn-type $ Fn (List SnippetRecord) Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get items idx)
              (:none) acc
              (:some s)
                let
                    card $ keyed-element
                      str |snip- $ :id s
                      comp-snippet-card s
                  recur items (+ idx 1) n $ .append acc card
        'comp-account-tab $ %{} 'CodeEntry $ :code
          quote $ defn comp-account-tab (store)
            fn-type $ Fn AppStore $ -> Element
            let
                user-opt $ :user store
                health-opt $ :health store
              div
                {} $ :class-name |card
                h2 $ {} (:class-name |card-title) (:inner-text "|账号与服务状态")
                match user-opt
                  (:none)
                    p $ {} (:class-name |card-sub) (:inner-text "|未登录")
                  (:some u)
                    div
                      {} $ :class-name |field
                      div $ {} $ :inner-text
                        str "|用户名：" $ :username u
                      div $ {} $ :inner-text
                        str "|昵称：" $ :nickname u
                      div $ {} (:class-name |snippet-meta)
                        :inner-text $ str "|注册时间：" $ format-time-ms (:created-at-ms u)
                match health-opt
                  (:none)
                    span $ {}
                  (:some h)
                    div
                      {} $ :class-name |row-wrap
                      span $ {} (:class-name |pill)
                        :inner-text $ str "|数据库：" $ if (:db-ok h) "|正常" "|异常"
                      span $ {} (:class-name |pill)
                        :inner-text $ str "|COS 直传：" $ if (:cos-configured h) "|已配置" "|未配置"
                div
                  {} $ :class-name |row-wrap
                  button $ {} (:class-name |btn) (:inner-text "|手机扫码登录")
                    :on-click $ fn (_e _d!)
                      fn-type $ Fn RespoEvent
                        Fn WebOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      show-qr-login!
                  button $ {} (:class-name "|btn btn-danger") (:inner-text "|退出登录")
                    :on-click $ on-op $ WebOp :logout
        'comp-app $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-app (store)
            div
              {} $ :class-name |app-root
              comp-topbar store
              div
                {} $ :class-name |app-shell
                comp-banners store
                if (:checking-auth store)
                  div
                    {} $ :class-name |card
                    div $ {} (:class-name |empty-state) (:inner-text "|正在检查登录状态...")
                  match (:user store)
                    (:none) (comp-auth-panel store)
                    (:some _)
                      div ({})
                        match (:tab store)
                          (:board) (comp-board-tab store)
                          (:account) (comp-account-tab store)
                        comp-mobile-tabbar store
          :schema $ quote $ Fn AppStore (-> Component) (:features :js-ffi)
        'comp-auth-panel $ %{} 'CodeEntry $ :code
          quote $ defn comp-auth-panel (store)
            fn-type $ Fn AppStore $ -> Element
            let
                reg? $ match (:auth-mode store)
                  (:register) true
                  (:login) false
              div
                {} $ :class-name |auth-wrap
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |auth-hero
                    span $ {} $ :class-name |auth-logo
                    h1 $ {} (:class-name |card-title) (:inner-text |Copyboard)
                    p $ {} (:class-name |card-sub) (:inner-text "|文本、图片与文件跨设备云剪贴板")
                  div
                    {} $ :class-name |segmented
                    button $ {}
                      :class-name $ if reg? |seg-btn "|seg-btn seg-btn-active"
                      :inner-text "|登录"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :login)
                    button $ {}
                      :class-name $ if reg? "|seg-btn seg-btn-active" |seg-btn
                      :inner-text "|注册"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :register)
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|用户名")
                    input $ {} (:class-name |input) (:type |text) (:placeholder "|输入用户名（2-32 字符）")
                      :value $ :auth-username store
                      :on-input $ on-input-op $ fn (v) (WebOp :set-auth-username v)
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|密码")
                    input $ {} (:class-name |input) (:type |password) (:placeholder "|至少 8 位密码")
                      :value $ :auth-password store
                      :on-input $ on-input-op $ fn (v) (WebOp :set-auth-password v)
                  if (not reg?)
                    span $ {}
                    div
                      {} $ :class-name |field
                      span $ {} (:class-name |field-label) (:inner-text "|昵称（可选）")
                      input $ {} (:class-name |input) (:type |text) (:placeholder "|显示名称")
                        :value $ :auth-nickname store
                        :on-input $ on-input-op $ fn (v) (WebOp :set-auth-nickname v)
                  if (not reg?)
                    span $ {}
                    div
                      {} $ :class-name |field
                      span $ {} (:class-name |field-label) (:inner-text "|邀请码")
                      input $ {} (:class-name |input) (:type |text) (:placeholder "|输入注册邀请码")
                        :value $ :auth-invite store
                        :on-input $ on-input-op $ fn (v) (WebOp :set-auth-invite v)
                  button $ {} (:class-name "|btn btn-primary")
                    :disabled $ :submitting store
                    :inner-text $ if (:submitting store) "|处理中..." $ if reg? "|注册并进入" "|登录"
                    :on-click $ on-op $ WebOp :submit-auth
                  button $ {} (:class-name |btn) (:inner-text "|扫码登录")
                    :on-click $ fn (_e _d!)
                      fn-type $ Fn RespoEvent
                        Fn WebOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      scan-qr-login!
        'comp-banners $ %{} 'CodeEntry $ :code
          quote $ defn comp-banners (store)
            fn-type $ Fn AppStore $ -> Element
            div ({})
              if
                .empty? $ :error-msg store
                span $ {}
                div
                  {} $ :class-name "|banner banner-err"
                  span $ {} $ :inner-text (:error-msg store)
                  button $ {} (:class-name "|btn btn-sm") (:inner-text "|关闭")
                    :on-click $ on-op $ WebOp :clear-messages
              if
                .empty? $ :notice-msg store
                span $ {}
                div
                  {} $ :class-name "|banner banner-ok"
                  span $ {} $ :inner-text (:notice-msg store)
                  button $ {} (:class-name "|btn btn-sm") (:inner-text "|好")
                    :on-click $ on-op $ WebOp :clear-messages
              if
                not $ :uploading store
                span $ {}
                div
                  {} $ :class-name "|banner banner-hint"
                  span $ {} $ :inner-text
                    if
                      .empty? $ :upload-status store
                      , "|正在上传到腾讯云 COS..." $ :upload-status store
        'comp-board-tab $ %{} 'CodeEntry $ :code
          quote $ defn comp-board-tab (store)
            fn-type $ Fn AppStore $ -> Element
            let
                all-items $ :snippets store
                filtered $ filter-snippets-loop all-items 0 (.len all-items) (:filter-kind store) (:search-query store) ([])
                fk $ :filter-kind store
                search-visible? $ or (:search-open store)
                  not $ .empty? $ :search-query store
              div
                {} $ :class-name |split-desktop
                div
                  {} $ :class-name |composer-card
                  textarea $ {} (:class-name |composer-textarea) (:placeholder "|输入文本，或直接 Ctrl+V / ⌘V 粘贴截图与文件...")
                    :value $ :draft-text store
                    :on-input $ on-input-op $ fn (v) (WebOp :set-draft-text v)
                  div
                    {} $ :class-name |composer-actions
                    create-element :label
                      {} $ :class-name |file-upload-label
                      span $ {} $ :inner-text
                        if (:uploading store) "|上传中..." "|上传文件"
                      input $ {} (:class-name |file-input-hidden) (:type |file)
                        :disabled $ :uploading store
                        :on-change $ on-file-upload-change
                    button $ {} (:class-name "|btn btn-primary btn-compact")
                      :disabled $ or (:submitting store)
                        .empty? $ .trim (:draft-text store) "| "
                      :inner-text $ if (:submitting store) "|保存中..." "|保存"
                      :on-click $ on-op $ WebOp :submit-text-snippet
                div
                  {} $ :class-name |board-feed
                  div
                    {} $ :class-name |feed-toolbar
                    div
                      {} $ :class-name |filter-tabs
                      button $ {}
                        :class-name $ if
                          filter-eq? fk $ FilterKind :all
                          , "|chip chip-active" |chip
                        :inner-text "|全部"
                        :on-click $ on-op $ WebOp :set-filter-kind (FilterKind :all)
                      button $ {}
                        :class-name $ if
                          filter-eq? fk $ FilterKind :text
                          , "|chip chip-active" |chip
                        :inner-text "|文本"
                        :on-click $ on-op $ WebOp :set-filter-kind (FilterKind :text)
                      button $ {}
                        :class-name $ if
                          filter-eq? fk $ FilterKind :image
                          , "|chip chip-active" |chip
                        :inner-text "|图片"
                        :on-click $ on-op $ WebOp :set-filter-kind (FilterKind :image)
                      button $ {}
                        :class-name $ if
                          filter-eq? fk $ FilterKind :file
                          , "|chip chip-active" |chip
                        :inner-text "|文件"
                        :on-click $ on-op $ WebOp :set-filter-kind (FilterKind :file)
                    div
                      {} $ :class-name |toolbar-right
                      span $ {} (:class-name |feed-count)
                        :inner-text $ str (.len filtered) "| 条"
                      button $ {}
                        :class-name $ if search-visible? "|action-link action-link-active" |action-link
                        :inner-text "|搜索"
                        :on-click $ on-op $ WebOp :toggle-search
                      button $ {} (:class-name |action-link) (:inner-text "|刷新")
                        :on-click $ on-op $ WebOp :refresh-snippets
                  if search-visible?
                    input $ {} (:class-name "|input search-input") (:type |search) (:placeholder "|筛选文本或文件名...")
                      :value $ :search-query store
                      :on-input $ on-input-op $ fn (v) (WebOp :set-search-query v)
                    span $ {}
                  if (.empty? filtered)
                    div $ {} (:class-name |empty-state) (:inner-text "|暂无记录，在左侧输入或直接 Ctrl+V / ⌘V 粘贴")
                    keyed->
                      {} $ :class-name |snippet-list
                      build-snippet-cards-loop filtered 0 (.len filtered) ([])
        'comp-mobile-tabbar $ %{} 'CodeEntry $ :code
          quote $ defn comp-mobile-tabbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                cur $ :tab store
              div
                {} $ :class-name |mobile-tabbar
                button
                  {}
                    :class-name $ if
                      tab-eq? cur $ TabKind :board
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :board)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|📋")
                  span $ {} $ :inner-text "|剪贴板"
                button
                  {}
                    :class-name $ if
                      tab-eq? cur $ TabKind :account
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :account)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|👤")
                  span $ {} $ :inner-text "|账号"
        'comp-snippet-card $ %{} 'CodeEntry $ :code
          quote $ defn comp-snippet-card (s)
            fn-type $ Fn SnippetRecord $ -> Element
            let
                kind $ :kind s
                file-name $ :file-name s
                mime-type $ :mime-type s
                size-str $ format-file-size $ :file-size s
                time-str $ format-time-ms $ :created-at-ms s
                file-sub $ cond
                    and (.empty? size-str) (.empty? mime-type)
                    , |
                  (.empty? size-str) mime-type
                  (.empty? mime-type) size-str
                  true $ str size-str "| · " mime-type
              div
                {} $ :class-name |snippet-card
                cond
                    = kind |image
                    a
                      {} (:class-name |snippet-image-link)
                        :href $ :content s
                        :target |_blank
                        :rel "|noopener noreferrer"
                      img $ {} (:class-name |snippet-image)
                        :src $ :content s
                        :alt $ if (.empty? file-name) |image file-name
                  (= kind |file)
                    a
                      {} (:class-name |snippet-file-row)
                        :href $ :content s
                        :target |_blank
                        :rel "|noopener noreferrer"
                      span $ {} $ :class-name |snippet-file-dot
                      div
                        {} $ :class-name |snippet-file-info
                        div $ {} (:class-name |snippet-file-name)
                          :inner-text $ if (.empty? file-name) "|未命名文件" file-name
                        if (.empty? file-sub)
                          span $ {}
                          div $ {} (:class-name |snippet-file-sub) (:inner-text file-sub)
                  true $ pre $ {} (:class-name |snippet-text)
                    :inner-text $ :content s
                div
                  {} $ :class-name |snippet-footer
                  div
                    {} $ :class-name |snippet-footer-meta
                    span $ {} $ :inner-text time-str
                    if
                      and (not= kind |file)
                        not $ .empty? file-name
                      span $ {} (:class-name |snippet-meta-file)
                        :inner-text $ str "|· " file-name
                      span $ {}
                    if
                      and (not= kind |file)
                        not $ .empty? size-str
                      span $ {} $ :inner-text (str "|· " size-str)
                      span $ {}
                  div
                    {} $ :class-name |snippet-footer-actions
                    button $ {} (:class-name |action-link) (:inner-text "|复制")
                      :on-click $ on-op $ WebOp :copy-text (:content s)
                    if (= kind |text)
                      span $ {}
                      a $ {} (:class-name |action-link)
                        :href $ :content s
                        :target |_blank
                        :rel "|noopener noreferrer"
                        :inner-text "|打开"
                    button $ {} (:class-name "|action-link action-link-danger") (:inner-text "|删除")
                      :on-click $ on-op $ WebOp :delete-snippet (:id s)
        'comp-topbar $ %{} 'CodeEntry $ :code
          quote $ defn comp-topbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                cur $ :tab store
                user-opt $ :user store
              div
                {} $ :class-name |topbar
                div
                  {} $ :class-name |topbar-inner
                  div
                    {} $ :class-name |brand
                    span $ {} $ :class-name |brand-logo
                    span $ {} (:class-name |brand-title) (:inner-text |Copyboard)
                    match user-opt
                      (:none)
                        span $ {}
                      (:some u)
                        span $ {} (:class-name |brand-user)
                          :inner-text $ str |@ $ :username u
                  match user-opt
                    (:none)
                      span $ {}
                    (:some _)
                      div
                        {} $ :class-name |desktop-nav
                        button $ {}
                          :class-name $ if
                            tab-eq? cur $ TabKind :board
                            , "|nav-btn nav-btn-active" |nav-btn
                          :inner-text "|剪贴板"
                          :on-click $ on-op $ WebOp :set-tab (TabKind :board)
                        button $ {}
                          :class-name $ if
                            tab-eq? cur $ TabKind :account
                            , "|nav-btn nav-btn-active" |nav-btn
                          :inner-text "|账号"
                          :on-click $ on-op $ WebOp :set-tab (TabKind :account)
        'filter-eq? $ %{} 'CodeEntry $ :code
          quote $ defn filter-eq? (a b)
            fn-type $ Fn FilterKind FilterKind $ -> Bool
            match a
              (:all)
                match b
                  (:all) true
                  _ false
              (:text)
                match b
                  (:text) true
                  _ false
              (:image)
                match b
                  (:image) true
                  _ false
              (:file)
                match b
                  (:file) true
                  _ false
        'filter-snippets-loop $ %{} 'CodeEntry $ :code
          quote $ defn filter-snippets-loop (items idx n fk q acc)
            fn-type $ Fn (List SnippetRecord) Number Number FilterKind String (List SnippetRecord)
              -> $ List SnippetRecord
            if (>= idx n) acc $ match (.get items idx)
              (:none) acc
              (:some s)
                let
                    next-acc $ if (snippet-matches? s fk q) (.append acc s) acc
                  recur items (+ idx 1) n fk q next-acc
        'format-file-size $ %{} 'CodeEntry $ :code
          quote $ defn format-file-size (n)
            fn-type $ Fn Number $ -> String
            cond
                <= n 0
                , |
              (< n 1024) (str n "| B")
              (< n 1048576)
                str
                  /
                    floor $ * (/ n 1024) 10
                    , 10
                  , "| KB"
              true $ str
                /
                  floor $ * (/ n 1048576) 100
                  , 100
                , "| MB"
        'format-time-ms $ %{} 'CodeEntry $ :code
          quote $ defn format-time-ms (ms)
            fn-type $ Fn Number $ -> String
            let
                total-min $ floor $ /
                  + ms $ * 8 3600000
                  , 60000
                days-since-epoch $ floor $ / total-min 1440
                min-of-day $ - total-min $ * days-since-epoch 1440
                hh $ floor $ / min-of-day 60
                mm $ - min-of-day $ * hh 60
                z $ + days-since-epoch 719468
                era $ floor $ /
                  if (>= z 0) z $ - z 146096
                  , 146097
                doe $ - z $ * era 146097
                yoe $ floor $ /
                  -
                    +
                      - doe $ floor $ / doe 1460
                      floor $ / doe 36524
                    floor $ / doe 146096
                  , 365
                y $ + yoe $ * era 400
                doy $ - doe $ -
                  + (* 365 yoe)
                    floor $ / yoe 4
                  floor $ / yoe 100
                mp $ floor $ /
                  + (* 5 doy) 2
                  , 153
                d $ +
                  - doy $ floor $ /
                    + (* 153 mp) 2
                    , 5
                  , 1
                mo $ if (< mp 10) (+ mp 3) (- mp 9)
                yr $ if (<= mo 2) (+ y 1) y
              str yr |- (pad2 mo) |- (pad2 d) "| " (pad2 hh) |: $ pad2 mm
        'on-file-upload-change $ %{} 'CodeEntry $ :code
          quote $ defn on-file-upload-change ()
            fn-type $ Fn $ ->
              Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :js-ffi :state
            fn (e d!)
              fn-type $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :js-ffi :state
              let
                  dom-ev $ :event e
                match
                  extract-first-input-file $ dom-ev :target
                  (:none) &unit
                  (:some f)
                    d! $ WebOp :upload-file f
        'on-input-op $ %{} 'CodeEntry $ :code
          quote $ defn on-input-op (make-op)
            fn-type $ Fn
              Fn String $ -> WebOp
              -> $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :js-ffi :state
            fn (e d!)
              fn-type $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :js-ffi :state
              d! $ make-op $ read-event-value e
        'on-op $ %{} 'CodeEntry $ :code
          quote $ defn on-op (op)
            fn-type $ Fn WebOp $ ->
              Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
            fn (_e d!)
              fn-type $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
              d! op
        'pad2 $ %{} 'CodeEntry $ :code
          quote $ defn pad2 (n)
            fn-type $ Fn Number $ -> String
            if (< n 10) (str |0 n) (str n)
        'read-event-value $ %{} 'CodeEntry $ :code
          quote $ defn read-event-value (e)
            fn-type $ Fn RespoEvent (-> String) (:features :js-ffi)
            let
                dom-ev $ :event e
              match
                js-nullish->option $ dom-ev :target
                (:none) |
                (:some target) (target :value)
        'snippet-matches? $ %{} 'CodeEntry $ :code
          quote $ defn snippet-matches? (s filter-kind q)
            fn-type $ Fn SnippetRecord FilterKind String $ -> Bool
            let
                kind-ok? $ match filter-kind
                  (:all) true
                  (:text)
                    = (:kind s) |text
                  (:image)
                    = (:kind s) |image
                  (:file)
                    = (:kind s) |file
                trimmed-q $ .trim q "| "
              if (not kind-ok?) false $ if (.empty? trimmed-q) true $ or
                .includes? (:content s) trimmed-q
                or
                  .includes? (:file-name s) trimmed-q
                  .includes? (:mime-type s) trimmed-q
        'tab-eq? $ %{} 'CodeEntry $ :code
          quote $ defn tab-eq? (a b)
            fn-type $ Fn TabKind TabKind $ -> Bool
            match a
              (:board)
                match b
                  (:board) true
                  _ false
              (:account)
                match b
                  (:account) true
                  _ false
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-ui $ :require
          app.wasi.domain :refer $ AuthUser HealthInfo SnippetRecord
          app.wasi.web-api :refer $ extract-first-input-file scan-qr-login! show-qr-login!
          app.wasi.web-types :refer $ AppStore AuthMode FilterKind TabKind WebOp
          respo.core :refer $ <> a button create-element defcomp div h1 h2 img input keyed-> keyed-element p pre span textarea
          respo.schema :refer $ ChildPair Component Element RespoEvent
