interface Todo {
  id: number;
  title: string;
  done: boolean;
}

export function toggle(todo: Todo): Todo {
  return { ...todo, done: !todo.done };
}

const todos: Todo[] = [
  { id: 1, title: "record a demo", done: false },
  { id: 2, title: "ship it", done: false },
];

// FIXME: persist todos somewhere
console.log(todos.map(toggle));
