# Baby Poppy Meal Train: setup (about 15 minutes)

## 1. Make the free database (Supabase)
1. Go to supabase.com, sign up, and create a **New project** (e.g. `poppy-meal-train`, region US East or US Central).
2. Copy `setup.sql` into the Supabase SQL editor and change the organizer passcode there, not in this repo, on the line marked `>>> CHANGE THIS <<<` (it's `poppy-2026` right now).
3. In Supabase, open **SQL Editor**, then **New query**. Paste all of `setup.sql` and click **Run**.
4. Open **Project Settings**, then **API** (or the **Connect** button). Copy:
   - the **Project URL** (`https://xxxx.supabase.co`)
   - the **anon / publishable** key. **Never** use the `service_role` / secret key.

## 2. Fill in the page
Open `index.html` in a text editor and edit the `CONFIG` block at the top of the `<script>`:
- `SUPABASE_URL` and `SUPABASE_ANON_KEY`
- `parents`, plus the `details` list (allergies, favorites, dislikes, how many are eating, drop-off window)
- `estimatedHome`: your best guess for Night 1 (currently Dec 24)
- `nights`: how many nights of meals (currently 14)
- `photo` (optional): put a photo such as `photo.jpg` in the same folder and set `photo: "photo.jpg"`

Preview with fake sign-ups by opening `index.html?demo` (or `index.html?demo&home=2026-12-20` to see it after Poppy is home).

## 3. Put it online (Vercel)
This repo is connected to Vercel, so every push to `main` updates the live site automatically.
1. In Vercel: **Add New** → **Project** → import `poppy-meal-train` → leave the settings as they are → **Deploy**.
2. Optional: under **Settings** → **Domains**, rename it to something like `poppy-meal-train.vercel.app`.

## 4. When Poppy comes home
1. On your phone, open your link with `?organizer` at the end, e.g. `poppy-meal-train.netlify.app/?organizer`. Bookmark it.
2. Enter your passcode. Your phone will remember it.
3. Set **Home on** to the day they got home from the hospital and tap **Save**. Every night's date updates for everyone.
4. Type the address in **Address for texts** (it's only saved on your phone).
5. Tap **Text** next to each volunteer. It opens Messages with their final date, the address and the link already written, so you just hit send. They can add the date to their calendar from the page.

The organizer screen also lets you **Move** someone to a different night or **Remove** them. You can do the same in Supabase's **Table Editor**.

## Good to know
- Supabase pauses free projects after about a week with no visits. Once the link is out, the traffic keeps it awake. If it ever pauses, click **Restore** in Supabase.
- Before sending the link, sign up for a test night on your own iPhone and try **Apple Calendar**. Then remove the test from the organizer screen.

## 5. Part 2: announcement, coffee drops, notes and Abby & Connor's page
1. In Supabase, open **SQL Editor**, then **New query**. Paste all of `setup-2.sql` and click **Run**. It only adds new things, so existing sign-ups and your passcode stay exactly as they are.
2. Refresh the meal train. You'll see **☕ Coffee drops** and **Write Abby & Connor a note**.
3. On the organizer page (`/?organizer`):
   - **Baby announcement:** fill in only what Abby & Connor want shared (name, birthday, weight, a short note). It appears at the top of the meal train. **Hide it** removes it.
   - **For Abby & Connor:** their private page link. **Text Abby & Connor** opens Messages with the link and a sweet note; pick them as the recipients. **Preview** lets you see what they'll see.
   - **Coffee drops** and **Notes:** see everyone who signed up, text coffee people their day, and remove any note that shouldn't be there.
- Meal and coffee texts now include a link for people to leave Abby & Connor a note (`/?note`).
- On their page, **Save as PDF / Print** turns everything into a keepsake for the baby book.

## 6. Part 3: sign-up notes on Abby & Connor's page
1. First, open the organizer page and read the notes people already left when signing up. The form used to call that box private, so make sure none of them were meant only for you (anything like "I can only do weekends").
2. In Supabase, open **SQL Editor**, then **New query**. Paste in `setup-3.sql` and click **Run**.
3. Each person's note now shows under their meal on Abby & Connor's page. The sign-up form now says the note goes to Abby & Connor.

## 7. Part 4: "Share the news" + birth announcement texts
1. In Supabase, open **SQL Editor**, then **New query**. Paste in `setup-4.sql` and click **Run**. It only adds new things.
2. Abby & Connor's page now has:
   - An overview card at the top explaining each section (they can hide it), plus a **?** button that opens the full guide anytime.
   - **Share the news:** they fill in the baby's name, birthday, weight and a note. It updates the meal train banner, the announcement texts and the keepsake PDF. It's the same announcement as on the organizer page, so either of you can fill it in.
   - **Who should hear the news?:** they add names and phone numbers. Once the baby info is in, each person gets a **Text** button with the announcement already written. **Copy message** is for group chats.
3. The organizer page has the same list under **Birth announcement texts**. Whoever texts someone, it's checked off for everyone ("✓ Texted by Ashlan" or "✓ Texted by Abby & Connor"). **Undo** un-checks it.
